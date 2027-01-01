import { useEffect, useMemo, useState } from "react";
import type { Session } from "@supabase/supabase-js";
import { backendMode, supabase } from "./lib/supabase";

type Product = { id: string; name: string; sku: string; category: string; price: number; stock: number; color: string; mark: string; currency?: string; barcode?: string; trackInventory?: boolean; onHand?: number; reserved?: number; taxExempt?:boolean; taxRateBpsOverride?:number|null };
type CartLine = { product: Product; quantity: number };
type SaleRow = { id:string; receipt_number:string; status:string; currency:string; subtotal_minor:number; tax_minor:number; discount_minor:number; total_minor:number; created_at:string };
type InvoiceRow = { id:string; sale_id:string; invoice_number:string; currency:string; customer_name:string; customer_email:string|null; customer_phone:string|null; subtotal_minor:number; tax_minor:number; tax_rate_bps_snapshot:number; tax_mode_snapshot:string; tax_label_snapshot:string; discount_minor:number; total_minor:number; issued_at:string };
type InvoiceItemRow = { id:string; sku_snapshot:string; name_snapshot:string; quantity:number; unit_price_minor:number; line_total_minor:number; tax_minor:number; tax_rate_bps_snapshot:number; tax_mode_snapshot:string; tax_label_snapshot:string; tax_exempt_snapshot:boolean };
type CustomerRow = { id:string; display_name:string; email:string|null; phone:string|null };
type SupplierRow = { id:string; name:string; contact_name:string|null; email:string|null; phone:string|null };
type TeamMemberRow = { user_id:string; email:string|null; role:string; joined_at:string };
type PurchaseRow = { id:string; order_number:string; status:string; currency:string; total_minor:number; created_at:string; supplier_id:string };
type ReturnRow = { id:string; receipt_number:string; status:string; refund_total_minor:number; reason:string; created_at:string };

const products: Product[] = [
  { id:"p1",name:"Classic T-Shirt",sku:"APP-001",category:"Apparel",price:2400,stock:42,color:"#e8e4ff",mark:"T" },
  { id:"p2",name:"Everyday Sneakers",sku:"SHO-014",category:"Footwear",price:8900,stock:18,color:"#e0f0e9",mark:"S" },
  { id:"p3",name:"Canvas Tote",sku:"ACC-008",category:"Accessories",price:1850,stock:65,color:"#f7eadc",mark:"C" },
  { id:"p4",name:"Wireless Earbuds",sku:"ELC-021",category:"Electronics",price:6200,stock:9,color:"#e3edf8",mark:"E" },
  { id:"p5",name:"Ceramic Bottle",sku:"HOM-004",category:"Home",price:2750,stock:31,color:"#f6e4eb",mark:"B" },
  { id:"p6",name:"Sport Cap",sku:"APP-017",category:"Apparel",price:1600,stock:24,color:"#e8eee2",mark:"C" },
  { id:"p7",name:"Leather Wallet",sku:"ACC-012",category:"Accessories",price:3950,stock:12,color:"#f3e8d7",mark:"W" },
  { id:"p8",name:"Smart Watch",sku:"ELC-033",category:"Electronics",price:12400,stock:6,color:"#e3e7f3",mark:"W" },
];
const currencyDigits = (currency:string):number => Number(new Intl.NumberFormat("en", { style:"currency", currency }).resolvedOptions().maximumFractionDigits ?? 2);
const money = (value:number,currency="JMD") => new Intl.NumberFormat("en-JM",{style:"currency",currency}).format(value);
const fromMinor = (value:number,currency:string) => value / Math.pow(10,currencyDigits(currency));

async function fetchWorkspaceData(preferredLocationId="",preferredRegisterId="") {
  if (!supabase) throw new Error("Supabase is not configured.");
  const memberships = await supabase.from("pos_memberships").select("organization_id,role").order("created_at",{ascending:true}).limit(1);
  if (memberships.error) throw memberships.error;
  if (!memberships.data?.length) return null;
  const orgId = memberships.data[0].organization_id as string;
  const orgResult = await supabase.from("pos_organizations").select("id,name,base_currency").eq("id",orgId).single();
  if (orgResult.error) throw orgResult.error;
  const locationsResult = await supabase.from("pos_locations").select("id,name").eq("organization_id",orgId).eq("active",true).order("created_at",{ascending:true});
  if (locationsResult.error) throw locationsResult.error;
  const locations = (locationsResult.data ?? []) as {id:string;name:string}[];
  if (!locations.length) throw new Error("No active location is configured for this organization.");
  const selectedLocation = locations.find(x=>x.id===preferredLocationId) ?? locations[0];
  const registersResult = await supabase.from("pos_registers").select("id,name").eq("organization_id",orgId).eq("location_id",selectedLocation.id).eq("active",true).order("created_at",{ascending:true});
  if (registersResult.error) throw registersResult.error;
  const registers = (registersResult.data ?? []) as {id:string;name:string}[];
  if (!registers.length) throw new Error("No active register is configured for this location.");
  const selectedRegister = registers.find(x=>x.id===preferredRegisterId) ?? registers[0];
  const shiftResult = await supabase.from("pos_register_shifts").select("id,opening_float_minor,opened_at").eq("organization_id",orgId).eq("register_id",selectedRegister.id).eq("status","open").order("opened_at",{ascending:false}).limit(1).maybeSingle();
  if (shiftResult.error) throw shiftResult.error;
  const [productsResult,inventoryResult] = await Promise.all([
    supabase.from("pos_products").select("id,sku,barcode,name,category,unit_price_minor,currency,track_inventory,tax_exempt,tax_rate_bps_override").eq("organization_id",orgId).eq("active",true).order("name"),
    supabase.from("pos_inventory").select("product_id,quantity_on_hand,quantity_reserved").eq("organization_id",orgId).eq("location_id",selectedLocation.id)
  ]);
  if (productsResult.error) throw productsResult.error;
  if (inventoryResult.error) throw inventoryResult.error;
  const stock = new Map((inventoryResult.data ?? []).map((row:any)=>[row.product_id,Number(row.quantity_on_hand)-Number(row.quantity_reserved)]));
  const palette:Record<string,string> = {Apparel:"#e8e4ff",Footwear:"#e0f0e9",Accessories:"#f7eadc",Electronics:"#e3edf8",Home:"#f6e4eb"};
  const mapped:Product[] = (productsResult.data ?? []).map((p:any)=>({
    id:p.id,name:p.name,sku:p.sku,barcode:p.barcode ?? "",category:p.category ?? "Other",
    price:fromMinor(Number(p.unit_price_minor),p.currency),currency:p.currency,stock:stock.get(p.id) ?? 0,onHand:Number((inventoryResult.data ?? []).find((row:any)=>row.product_id===p.id)?.quantity_on_hand ?? 0),reserved:Number((inventoryResult.data ?? []).find((row:any)=>row.product_id===p.id)?.quantity_reserved ?? 0),
    trackInventory:p.track_inventory,taxExempt:Boolean(p.tax_exempt),taxRateBpsOverride:p.tax_rate_bps_override==null?null:Number(p.tax_rate_bps_override),color:palette[p.category ?? ""] ?? "#e8edf0",mark:(p.name ?? "P").slice(0,1).toUpperCase()
  }));
  return {organization:{id:orgResult.data.id,name:orgResult.data.name,currency:orgResult.data.base_currency,role:String(memberships.data[0].role)},locations,registers,locationId:selectedLocation.id,locationName:selectedLocation.name,registerId:selectedRegister.id,registerName:selectedRegister.name,shiftId:shiftResult.data?.id ?? "",openingFloatMinor:Number(shiftResult.data?.opening_float_minor ?? 0),products:mapped};
}

export default function App() {
  const [category,setCategory] = useState("All items");
  const [isOnline,setIsOnline] = useState(typeof navigator==="undefined" ? true : navigator.onLine);
  const [session,setSession] = useState<Session|null>(null);
  const [authReady,setAuthReady] = useState(backendMode!=="connected");
  const [authMode,setAuthMode] = useState<"signin"|"signup">("signin");
  const [authEmail,setAuthEmail] = useState("");
  const [authPassword,setAuthPassword] = useState("");
  const [authBusy,setAuthBusy] = useState(false);
  const [authError,setAuthError] = useState("");
  const [organization,setOrganization] = useState<{id:string;name:string;currency:string;role:string}|null>(null);
  const [locationId,setLocationId] = useState("");
  const [registerId,setRegisterId] = useState("");
  const [shiftId,setShiftId] = useState("");
  const [openingFloat,setOpeningFloat] = useState("0");
  const [countedCash,setCountedCash] = useState("");
  const [showCloseShift,setShowCloseShift] = useState(false);
  const [registerName,setRegisterName] = useState("");
  const [locationOptions,setLocationOptions] = useState<{id:string;name:string}[]>([]);
  const [registerOptions,setRegisterOptions] = useState<{id:string;name:string}[]>([]);
  const [liveProducts,setLiveProducts] = useState<Product[]|null>(null);
  const [workspaceLoading,setWorkspaceLoading] = useState(false);
  const [workspaceReload,setWorkspaceReload] = useState(0);
  const [organizationName,setOrganizationName] = useState("");
  const [organizationCurrency,setOrganizationCurrency] = useState("JMD");
  const [workspaceError,setWorkspaceError] = useState("");
  const [showProductForm,setShowProductForm] = useState(false);
  const [productForm,setProductForm] = useState({sku:"",barcode:"",name:"",category:"Accessories",price:"",quantity:"0",taxExempt:false,taxRateOverride:""});
  const [taxProductEditor,setTaxProductEditor] = useState<{id:string;exempt:boolean;rateInput:string}|null>(null);
  const [adjustProductId,setAdjustProductId] = useState("");
  const [adjustForm,setAdjustForm] = useState({delta:"",reason:""});
  const [operationBusy,setOperationBusy] = useState(false);
  const [sales,setSales] = useState<SaleRow[]>([]);
  const [reportPeriod,setReportPeriod] = useState("30");
  const [invoices,setInvoices] = useState<InvoiceRow[]>([]);
  const [selectedInvoice,setSelectedInvoice] = useState<InvoiceRow|null>(null);
  const [invoiceItems,setInvoiceItems] = useState<InvoiceItemRow[]>([]);
  const [invoiceLoading,setInvoiceLoading] = useState(false);
  const [customers,setCustomers] = useState<CustomerRow[]>([]);
  const [suppliers,setSuppliers] = useState<SupplierRow[]>([]);
  const [purchaseOrders,setPurchaseOrders] = useState<PurchaseRow[]>([]);
  const [returns,setReturns] = useState<ReturnRow[]>([]);
  const [teamMembers,setTeamMembers] = useState<TeamMemberRow[]>([]);
  const [teamEmail,setTeamEmail] = useState("");
  const [teamRole,setTeamRole] = useState("cashier");
  const [taxConfig,setTaxConfig] = useState({enabled:false,label:"Tax",rateBps:0,mode:"exclusive" as "exclusive"|"inclusive"});
  const [taxRateInput,setTaxRateInput] = useState("0.00");
  const [showCustomerForm,setShowCustomerForm] = useState(false);
  const [customerForm,setCustomerForm] = useState({name:"",email:"",phone:""});
  const [showSupplierForm,setShowSupplierForm] = useState(false);
  const [supplierForm,setSupplierForm] = useState({name:"",contact:"",email:"",phone:"",tax:""});
  const [showPurchaseForm,setShowPurchaseForm] = useState(false);
  const [purchaseForm,setPurchaseForm] = useState({supplierId:"",productId:"",quantity:"1",unitCost:"0"});
  const [receivePoId,setReceivePoId] = useState("");
  const [receiveLines,setReceiveLines] = useState<{id:string;sku:string;quantity_ordered:number;quantity_received:number}[]>([]);
  const [receiveLineId,setReceiveLineId] = useState("");
  const [receiveQuantity,setReceiveQuantity] = useState("1");
  const [showReturnForm,setShowReturnForm] = useState(false);
  const [returnSaleId,setReturnSaleId] = useState("");
  const [returnItems,setReturnItems] = useState<{id:string;name:string;quantity:number;unitPrice:number}[]>([]);
  const [returnForm,setReturnForm] = useState({saleItemId:"",quantity:"1",method:"cash",reason:"",restock:true});

  const [query,setQuery] = useState("");
  const [cart,setCart] = useState<CartLine[]>([]);
  const [selectedCustomerId,setSelectedCustomerId] = useState("");
  const [notice,setNotice] = useState("");
  const [lastReceipt,setLastReceipt] = useState<{receiptNumber:string;currency:string;subtotal:number;tax:number;taxLabel:string;taxMode:string;total:number;lines:{name:string;quantity:number;unitPrice:number}[];createdAt:string}|null>(null);
  const [active,setActive] = useState("Checkout");
  const categories = ["All items","Apparel","Footwear","Accessories","Electronics","Home"];

  useEffect(()=>{
    const online=()=>setIsOnline(true);
    const offline=()=>setIsOnline(false);
    window.addEventListener("online",online);window.addEventListener("offline",offline);
    return ()=>{window.removeEventListener("online",online);window.removeEventListener("offline",offline);};
  },[]);

  useEffect(()=>{
    if(!supabase){setAuthReady(true);return;}
    let alive=true;
    supabase.auth.getSession().then(({data,error})=>{
      if(!alive)return;
      if(error)setAuthError(error.message);
      setSession(data.session);
      setAuthReady(true);
    });
    const {data:{subscription}}=supabase.auth.onAuthStateChange((_event,nextSession)=>{
      if(!alive)return;
      setSession(nextSession);
      setAuthReady(true);
      if(!nextSession){setOrganization(null);setLiveProducts(null);setLocationId("");setRegisterId("");setShiftId("");}
    });
    return ()=>{alive=false;subscription.unsubscribe();};
  },[]);

  useEffect(()=>{
    if(!supabase || !session?.user)return;
    let alive=true;
    setWorkspaceLoading(true);setWorkspaceError("");
    fetchWorkspaceData(locationId,registerId).then(data=>{
      if(!alive)return;
      if(!data){setOrganization(null);setLiveProducts([]);setLocationId("");setRegisterId("");setShiftId("");return;}
      setOrganization(data.organization);setLocationId(data.locationId);setRegisterId(data.registerId);
      setLocationOptions(data.locations);setRegisterOptions(data.registers);
      setRegisterName(data.registerName);setShiftId(data.shiftId);setOpeningFloat(String(fromMinor(data.openingFloatMinor,data.organization.currency)));setLiveProducts(data.products);
    }).catch(error=>{if(alive)setWorkspaceError(error?.message ?? "Could not load POS workspace.");})
      .finally(()=>{if(alive)setWorkspaceLoading(false);});
    return ()=>{alive=false;};
  },[session?.user.id,workspaceReload,locationId,registerId]);

  useEffect(()=>{
    if(!supabase || !organization || !session?.user) return;
    let alive=true;
    supabase.from("pos_tax_settings").select("enabled,tax_label,rate_bps,price_mode").eq("organization_id",organization.id).maybeSingle().then(({data,error})=>{
      if(!alive)return;
      if(error){setWorkspaceError(error.message);return;}
      const next={enabled:Boolean(data?.enabled),label:String(data?.tax_label??"Tax"),rateBps:Number(data?.rate_bps??0),mode:(data?.price_mode??"exclusive") as "exclusive"|"inclusive"};
      setTaxConfig(next);setTaxRateInput((next.rateBps/100).toFixed(2));
    });
    return ()=>{alive=false;};
  },[organization?.id,workspaceReload,session?.user.id]);

  useEffect(()=>{
    const client=supabase;
    if(!client || !organization || !session?.user) return;
    let alive=true;
    const load=async()=>{
      try {
        if(active==="Orders" || active==="Reports"){
          const r=await client.from("pos_sales").select("id,receipt_number,status,currency,subtotal_minor,tax_minor,discount_minor,total_minor,created_at").eq("organization_id",organization.id).order("created_at",{ascending:false}).limit(1000);
          if(r.error) throw r.error;
          if(alive) setSales((r.data ?? []) as SaleRow[]);
          const invoiceResult=await client.from("pos_invoices").select("id,sale_id,invoice_number,currency,customer_name,customer_email,customer_phone,subtotal_minor,tax_minor,tax_rate_bps_snapshot,tax_mode_snapshot,tax_label_snapshot,discount_minor,total_minor,issued_at").eq("organization_id",organization.id).order("issued_at",{ascending:false}).limit(100);
          if(invoiceResult.error) throw invoiceResult.error;
          if(alive) setInvoices((invoiceResult.data ?? []) as InvoiceRow[]);
        }
        if(active==="Team & access"&&["owner","admin","manager"].includes(organization.role)){
          const r=await client.rpc("pos_list_team_members",{p_organization_id:organization.id});
          if(r.error) throw r.error;
          if(alive) setTeamMembers((r.data??[]) as TeamMemberRow[]);
        }
        if(active==="Customers" || active==="Checkout"){
          const r=await client.from("pos_customers").select("id,display_name,email,phone").eq("organization_id",organization.id).order("display_name").limit(200);
          if(r.error) throw r.error;
          if(alive) setCustomers((r.data ?? []) as CustomerRow[]);
        }
        if(active==="Suppliers" || active==="Purchasing"){
          const r=await client.from("pos_suppliers").select("id,name,contact_name,email,phone").eq("organization_id",organization.id).order("name").limit(200);
          if(r.error) throw r.error;
          if(alive) setSuppliers((r.data ?? []) as SupplierRow[]);
        }
        if(active==="Purchasing"){
          const r=await client.from("pos_purchase_orders").select("id,order_number,status,currency,total_minor,created_at,supplier_id").eq("organization_id",organization.id).order("created_at",{ascending:false}).limit(100);
          if(r.error) throw r.error;
          if(alive) setPurchaseOrders((r.data ?? []) as PurchaseRow[]);
        }
        if(active==="Returns"){
          const r=await client.from("pos_returns").select("id,receipt_number,status,refund_total_minor,reason,created_at").eq("organization_id",organization.id).order("created_at",{ascending:false}).limit(100);
          if(r.error) throw r.error;
          if(alive) setReturns((r.data ?? []) as ReturnRow[]);
        }
      } catch(error) {
        const message=error instanceof Error ? error.message : String(error);
        if(alive) setWorkspaceError(message || "Could not load this workspace.");
      }
    };
    void load();
    return ()=>{alive=false;};
  },[active,organization?.id,workspaceReload,session?.user.id]);

  const signIn = async () => {
    if(!supabase)return;
    setAuthBusy(true);setAuthError("");
    const result=authMode==="signin"
      ? await supabase.auth.signInWithPassword({email:authEmail,password:authPassword})
      : await supabase.auth.signUp({email:authEmail,password:authPassword});
    if(result.error)setAuthError(result.error.message);
    else if(authMode==="signup"&&!result.data.session)setAuthError("Check your email to confirm your account, then sign in.");
    setAuthBusy(false);
  };
  const signOut = async () => {if(supabase)await supabase.auth.signOut();setCart([]);};
  const createOrganization = async () => {
    if(!supabase)return;
    if(!isOnline){setWorkspaceError("Reconnect before creating your business workspace.");return;}
    setWorkspaceLoading(true);setWorkspaceError("");
    const {error}=await supabase.rpc("pos_create_organization",{p_name:organizationName,p_currency:organizationCurrency,p_location_name:"Main location",p_register_name:"Register 01"});
    if(error)setWorkspaceError(error.message);
    else setWorkspaceReload(value=>value+1);
    setWorkspaceLoading(false);
  };
  const createProduct = async () => {
    if(!supabase||!organization||!locationId){setNotice("Demo mode — product changes are not saved.");return;}
    if(!isOnline){setNotice("Reconnect before creating products.");return;}
    setOperationBusy(true);
    const {error}=await supabase.rpc("pos_create_product_with_tax",{
      p_organization_id:organization.id,p_location_id:locationId,p_sku:productForm.sku,p_barcode:productForm.barcode||null,
      p_name:productForm.name,p_category:productForm.category,p_unit_price_minor:Math.round(Number(productForm.price)*Math.pow(10,currencyDigits(currency))),
      p_currency:currency,p_initial_quantity:Number(productForm.quantity),p_tax_exempt:productForm.taxExempt,p_tax_rate_bps_override:productForm.taxRateOverride===""?null:Math.round(Number(productForm.taxRateOverride)*100)
    });
    setOperationBusy(false);
    if(error){setNotice(error.message);return;}
    setShowProductForm(false);setProductForm({sku:"",barcode:"",name:"",category:"Accessories",price:"",quantity:"0",taxExempt:false,taxRateOverride:""});
    setNotice("Product created and opening stock recorded.");setWorkspaceReload(value=>value+1);
  };
  const adjustInventory = async () => {
    if(!supabase||!organization||!locationId){setNotice("Demo mode — inventory changes are not saved.");return;}
    if(!isOnline){setNotice("Reconnect before changing inventory.");return;}
    setOperationBusy(true);
    const {error}=await supabase.rpc("pos_adjust_inventory",{
      p_organization_id:organization.id,p_location_id:locationId,p_product_id:adjustProductId,
      p_quantity_delta:Number(adjustForm.delta),p_note:adjustForm.reason
    });
    setOperationBusy(false);
    if(error){setNotice(error.message);return;}
    setAdjustProductId("");setAdjustForm({delta:"",reason:""});setNotice("Inventory adjustment recorded in the stock ledger.");setWorkspaceReload(value=>value+1);
  };
  const createPurchaseOrder = async () => {
    if(!supabase||!organization||!locationId||!isOnline)return;
    setOperationBusy(true);
    const {error}=await supabase.rpc("pos_create_purchase_order",{
      p_organization_id:organization.id,p_location_id:locationId,p_supplier_id:purchaseForm.supplierId,p_currency:currency,
      p_items:[{product_id:purchaseForm.productId,quantity:Number(purchaseForm.quantity),unit_cost_minor:Math.round(Number(purchaseForm.unitCost)*Math.pow(10,currencyDigits(currency)))}]
    });
    setOperationBusy(false);
    if(error){setNotice(error.message);return;}
    setShowPurchaseForm(false);setPurchaseForm({supplierId:"",productId:"",quantity:"1",unitCost:"0"});setNotice("Purchase order created.");setWorkspaceReload(value=>value+1);
  };
  const openReceive = async (poId:string) => {
    if(!supabase||!organization)return;
    const {data,error}=await supabase.from("pos_purchase_order_items").select("id,product_id,quantity_ordered,quantity_received").eq("organization_id",organization.id).eq("purchase_order_id",poId);
    if(error){setNotice(error.message);return;}
    const lines=(data??[]).map((row:any)=>({id:row.id,sku:catalogProducts.find(p=>p.id===row.product_id)?.sku??row.product_id.slice(0,8),quantity_ordered:Number(row.quantity_ordered),quantity_received:Number(row.quantity_received)})).filter(row=>row.quantity_ordered>row.quantity_received);
    if(!lines.length){setNotice("No outstanding quantities remain on this order.");return;}
    setReceivePoId(poId);setReceiveLines(lines);setReceiveLineId(lines[0].id);setReceiveQuantity(String(lines[0].quantity_ordered-lines[0].quantity_received));
  };
  const receivePurchaseOrder = async () => {
    if(!supabase||!organization||!isOnline)return;
    setOperationBusy(true);
    const {error}=await supabase.rpc("pos_receive_purchase_order",{p_organization_id:organization.id,p_purchase_order_id:receivePoId,p_receipts:[{purchase_order_item_id:receiveLineId,quantity:Number(receiveQuantity)}]});
    setOperationBusy(false);
    if(error){setNotice(error.message);return;}
    setReceivePoId("");setReceiveLines([]);setNotice("Purchase receipt recorded and stock updated.");setWorkspaceReload(value=>value+1);
  };
  const openReturn = async (saleId:string) => {
    if(!supabase||!organization)return;
    const {data,error}=await supabase.from("pos_sale_items").select("id,name_snapshot,quantity,unit_price_minor").eq("organization_id",organization.id).eq("sale_id",saleId);
    if(error){setNotice(error.message);return;}
    const items=(data??[]).map((row:any)=>({id:row.id,name:row.name_snapshot,quantity:Number(row.quantity),unitPrice:Number(row.unit_price_minor)}));
    if(!items.length){setNotice("No returnable items found for this sale.");return;}
    setReturnSaleId(saleId);setReturnItems(items);
    setReturnForm({saleItemId:items[0].id,quantity:"1",method:"cash",reason:"",restock:true});
    setShowReturnForm(true);
  };
  const processReturn = async () => {
    if(!supabase||!organization||!isOnline)return;
    setOperationBusy(true);
    const {data,error}=await supabase.rpc("pos_process_return_with_tax",{
      p_organization_id:organization.id,p_sale_id:returnSaleId,p_reason:returnForm.reason,p_method:returnForm.method,
      p_items:[{sale_item_id:returnForm.saleItemId,quantity:Number(returnForm.quantity),restock:returnForm.restock}]
    });
    setOperationBusy(false);
    if(error){setNotice(error.message);return;}
    setShowReturnForm(false);
    setNotice(data?.refund_status==="pending"?"Return recorded. Electronic refund is pending provider confirmation.":"Return and cash refund recorded.");
    setWorkspaceReload(value=>value+1);
  };
  const createCustomer = async () => {
    if(!supabase || !organization) return;
    if(!isOnline){setNotice("Reconnect before saving customer changes.");return;}
    setOperationBusy(true);
    const {error}=await supabase.from("pos_customers").insert({organization_id:organization.id,display_name:customerForm.name,email:customerForm.email||null,phone:customerForm.phone||null});
    setOperationBusy(false);
    if(error){setNotice(error.message);return;}
    setShowCustomerForm(false);setCustomerForm({name:"",email:"",phone:""});setNotice("Customer saved.");setWorkspaceReload(value=>value+1);
  };
  const createSupplier = async () => {
    if(!supabase || !organization) return;
    if(!isOnline){setNotice("Reconnect before saving supplier changes.");return;}
    setOperationBusy(true);
    const {error}=await supabase.rpc("pos_create_supplier",{p_organization_id:organization.id,p_name:supplierForm.name,p_contact_name:supplierForm.contact||null,p_email:supplierForm.email||null,p_phone:supplierForm.phone||null,p_tax_reference:supplierForm.tax||null});
    setOperationBusy(false);
    if(error){setNotice(error.message);return;}
    setShowSupplierForm(false);setSupplierForm({name:"",contact:"",email:"",phone:"",tax:""});setNotice("Supplier saved.");setWorkspaceReload(value=>value+1);
  };
  const openShift = async () => {
    if(!supabase||!organization||!locationId||!registerId)return;
    if(!isOnline){setNotice("Reconnect before opening the register.");return;}
    setOperationBusy(true);
    const {error}=await supabase.rpc("pos_open_register_shift",{
      p_organization_id:organization.id,p_location_id:locationId,p_register_id:registerId,
      p_opening_float_minor:Math.round(Number(openingFloat)*Math.pow(10,currencyDigits(currency)))
    });
    setOperationBusy(false);
    if(error){setNotice(error.message);return;}
    setNotice("Register shift opened. You can now record sales.");setWorkspaceReload(value=>value+1);
  };
  const closeShift = async () => {
    if(!supabase||!shiftId)return;
    if(!isOnline){setNotice("Reconnect before closing the register.");return;}
    setOperationBusy(true);
    const {data,error}=await supabase.rpc("pos_close_register_shift",{
      p_shift_id:shiftId,p_counted_cash_minor:Math.round(Number(countedCash)*Math.pow(10,currencyDigits(currency)))
    });
    setOperationBusy(false);
    if(error){setNotice(error.message);return;}
    const diff=fromMinor(Number(data?.difference_minor ?? 0),currency);
    setShowCloseShift(false);setCountedCash("");setNotice("Register closed. Cash variance: "+money(diff,currency));setWorkspaceReload(value=>value+1);
  };

  const viewInvoice = async (invoice:InvoiceRow) => {
    if(!supabase||!organization||!isOnline){setNotice("Reconnect to retrieve this invoice.");return;}
    setInvoiceLoading(true);setSelectedInvoice(invoice);setInvoiceItems([]);
    const {data,error}=await supabase.from("pos_invoice_items").select("id,sku_snapshot,name_snapshot,quantity,unit_price_minor,line_total_minor,tax_minor,tax_rate_bps_snapshot,tax_mode_snapshot,tax_label_snapshot,tax_exempt_snapshot").eq("organization_id",organization.id).eq("invoice_id",invoice.id).order("id");
    setInvoiceLoading(false);
    if(error){setSelectedInvoice(null);setNotice(error.message);return;}
    setInvoiceItems((data ?? []) as InvoiceItemRow[]);
  };

  const updateTaxSettings = async () => {
    if(!supabase||!organization||!isOnline)return;
    const rate=Number(taxRateInput);
    if(!Number.isFinite(rate)||rate<0||rate>100){setNotice("Tax rate must be between 0% and 100%.");return;}
    if(!taxConfig.label.trim()||taxConfig.label.trim().length>40){setNotice("Tax label must contain 1 to 40 characters.");return;}
    setOperationBusy(true);
    const {error}=await supabase.rpc("pos_update_tax_settings",{p_organization_id:organization.id,p_enabled:taxConfig.enabled,p_tax_label:taxConfig.label.trim(),p_rate_bps:Math.round(rate*100),p_price_mode:taxConfig.mode});
    setOperationBusy(false);
    if(error){setNotice(error.message);return;}
    setNotice("Tax settings saved. They apply to new sales only; existing sales retain their original tax snapshots.");
    setWorkspaceReload(value=>value+1);
  };

  const saveProductTaxSettings = async () => {
    if(!supabase||!organization||!taxProductEditor||!isOnline)return;
    const rate=taxProductEditor.rateInput===""?null:Number(taxProductEditor.rateInput);
    if(rate!==null&&(!Number.isFinite(rate)||rate<0||rate>100)){setNotice("Product tax rate must be between 0% and 100%.");return;}
    setOperationBusy(true);
    const {error}=await supabase.rpc("pos_update_product_tax_settings",{p_organization_id:organization.id,p_product_id:taxProductEditor.id,p_tax_exempt:taxProductEditor.exempt,p_tax_rate_bps_override:rate===null?null:Math.round(rate*100)});
    setOperationBusy(false);
    if(error){setNotice(error.message);return;}
    setTaxProductEditor(null);setNotice("Product tax treatment updated for future sales. Existing sales remain unchanged.");setWorkspaceReload(value=>value+1);
  };

  const addTeamMember = async () => {
    if(!supabase||!organization||!isOnline)return;
    setOperationBusy(true);
    const {error}=await supabase.rpc("pos_add_existing_team_member",{p_organization_id:organization.id,p_email:teamEmail.trim(),p_role:teamRole});
    setOperationBusy(false);
    if(error){setNotice(error.message);return;}
    setTeamEmail("");setNotice("Existing TIKORA account added to the POS team.");setWorkspaceReload(value=>value+1);
  };
  const updateTeamRole = async (userId:string,newRole:string) => {
    if(!supabase||!organization||!isOnline)return;
    setOperationBusy(true);
    const {error}=await supabase.rpc("pos_update_team_member_role",{p_organization_id:organization.id,p_target_user_id:userId,p_new_role:newRole});
    setOperationBusy(false);
    if(error){setNotice(error.message);return;}
    setNotice("Team member role updated.");setWorkspaceReload(value=>value+1);
  };
  const removeTeamMember = async (userId:string) => {
    if(!supabase||!organization||!isOnline)return;
    setOperationBusy(true);
    const {error}=await supabase.rpc("pos_remove_team_member",{p_organization_id:organization.id,p_target_user_id:userId});
    setOperationBusy(false);
    if(error){setNotice(error.message);return;}
    setNotice("Team member removed from this POS organization.");setWorkspaceReload(value=>value+1);
  };

  const issueInvoice = async (saleId:string) => {
    if(!supabase||!organization||!isOnline){setNotice("Reconnect and sign in to issue an invoice.");return;}
    setOperationBusy(true);
    const {data,error}=await supabase.rpc("pos_issue_invoice",{p_organization_id:organization.id,p_sale_id:saleId});
    setOperationBusy(false);
    if(error){setNotice(error.message);return;}
    setNotice(`Invoice ${data?.invoice_number ?? ""} issued successfully.`);setWorkspaceReload(value=>value+1);
  };

  const catalogProducts = backendMode==="connected" ? (liveProducts ?? []) : products;
  const currency = organization?.currency ?? "JMD";
  const visible = useMemo(()=>catalogProducts.filter(p=>(category==="All items"||p.category===category)&&`${p.name} ${p.sku} ${p.barcode ?? ""}`.toLowerCase().includes(query.toLowerCase())),[catalogProducts,category,query]);
  const reportCutoff = reportPeriod==="all" ? 0 : Date.now()-Number(reportPeriod)*24*60*60*1000;
  const reportSales = sales.filter(row=>reportCutoff===0||new Date(row.created_at).getTime()>=reportCutoff);
  const reportPaid = reportSales.filter(row=>row.status==="paid");
  const reportDaily = Object.values(reportSales.reduce((acc,row)=>{const day=new Date(row.created_at).toLocaleDateString("en-CA");const item=acc[day]??(acc[day]={day,count:0,paidCount:0,paidValue:0});item.count+=1;if(row.status==="paid"){item.paidCount+=1;item.paidValue+=fromMinor(Number(row.total_minor),row.currency);}return acc;},{} as Record<string,{day:string;count:number;paidCount:number;paidValue:number}>)).sort((a,b)=>b.day.localeCompare(a.day));
  const count = cart.reduce((sum,line)=>sum+line.quantity,0);
  const checkoutSubtotalMinor = cart.reduce((sum,line)=>sum+Math.round(line.product.price*Math.pow(10,currencyDigits(currency))*line.quantity),0);
  const checkoutTaxMinor = taxConfig.enabled ? cart.reduce((sum,line)=>{const lineMinor=Math.round(line.product.price*Math.pow(10,currencyDigits(currency))*line.quantity);const rate=line.product.taxExempt?0:line.product.taxRateBpsOverride??taxConfig.rateBps;return sum+(rate===0?0:taxConfig.mode==="inclusive"?Math.round(lineMinor*rate/(10000+rate)):Math.round(lineMinor*rate/10000));},0) : 0;
  const checkoutTotalMinor = taxConfig.mode==="inclusive" ? checkoutSubtotalMinor : checkoutSubtotalMinor+checkoutTaxMinor;
  const add = (product:Product) => {
    const current=cart.find(x=>x.product.id===product.id);
    if((product.trackInventory??true) && (current?.quantity??0)>=product.stock){setNotice("Not enough available stock for that quantity.");return;}
    setNotice("");setCart(list=>current?list.map(x=>x.product.id===product.id?{...x,quantity:x.quantity+1}:x):[...list,{product,quantity:1}]);
  };
  const adjust = (id:string,delta:number) => {
    const line=cart.find(x=>x.product.id===id);
    const product=line?.product;
    if(delta>0&&product&&(product.trackInventory??true)&&(line?.quantity??0)>=product.stock){setNotice("Not enough available stock for that quantity.");return;}
    setCart(current=>current.map(x=>x.product.id===id?{...x,quantity:x.quantity+delta}:x).filter(x=>x.quantity>0));
  };
  const completePreview = async () => {
    if(backendMode!=="connected"||!supabase||!organization||!locationId||!registerId||!shiftId){
      setNotice("Demo mode — this basket was not recorded as a sale. No payment was collected.");return;
    }
    if(!isOnline){setNotice("Offline mode — the basket is not submitted. Reconnect before recording a sale.");return;}
    setNotice("");setAuthError("");
    const {data,error}=await supabase.rpc("pos_commit_sale_with_tax",{
      p_organization_id:organization.id,p_location_id:locationId,p_register_id:registerId,
      p_items:cart.map(line=>({product_id:line.product.id,quantity:line.quantity})),
      p_payment_method:"cash",p_idempotency_key:crypto.randomUUID(),p_customer_id:selectedCustomerId||null
    });
    if(error){setNotice(error.message);return;}
    setLastReceipt({receiptNumber:data?.receipt_number??"",currency,subtotal:fromMinor(Number(data?.subtotal_minor??0),currency),tax:fromMinor(Number(data?.tax_minor??0),currency),taxLabel:String(data?.tax_label??"Tax"),taxMode:String(data?.tax_mode??"exclusive"),total:fromMinor(Number(data?.total_minor??0),currency),lines:cart.map(line=>({name:line.product.name,quantity:line.quantity,unitPrice:line.product.price})),createdAt:new Date().toISOString()});
    setCart([]);
    setNotice(`Cash sale ${data?.receipt_number ?? ""} recorded successfully.`);
    setWorkspaceReload(value=>value+1);
  };
  if(backendMode==="connected"&&!authReady)return <div className="auth-screen"><div className="auth-card"><span className="brand-mark">tp</span><h1>Loading TikPoint…</h1><p>Checking your secure session.</p></div></div>;
  if(backendMode==="connected"&&!session)return <div className="auth-screen"><div className="auth-card"><span className="brand-mark">tp</span><h1>{authMode==="signin"?"Welcome back":"Create your POS account"}</h1><p>Sign in to access your organization and register.</p><label>Email address<input type="email" value={authEmail} onChange={e=>setAuthEmail(e.target.value)} autoComplete="email" /></label><label>Password<input type="password" value={authPassword} onChange={e=>setAuthPassword(e.target.value)} autoComplete={authMode==="signin"?"current-password":"new-password"} /></label>{authError&&<div className="auth-error">{authError}</div>}<button className="primary-button auth-submit" disabled={authBusy||!authEmail||!authPassword} onClick={signIn}>{authBusy?"Please wait…":authMode==="signin"?"Sign in":"Create account"}</button><button className="auth-switch" onClick={()=>{setAuthMode(authMode==="signin"?"signup":"signin");setAuthError("");}}>{authMode==="signin"?"New to TikPoint? Create an account":"Already registered? Sign in"}</button></div></div>;
  if(backendMode==="connected"&&session&&workspaceLoading)return <div className="auth-screen"><div className="auth-card"><span className="brand-mark">tp</span><h1>Preparing your workspace…</h1><p>Loading your organization, register and catalogue.</p></div></div>;
  if(backendMode==="connected"&&session&&!organization)return <div className="auth-screen"><div className="auth-card"><span className="brand-mark">tp</span><h1>Set up your business</h1><p>Create your first organization, location and register.</p><label>Business name<input value={organizationName} onChange={e=>setOrganizationName(e.target.value)} placeholder="Your business name" /></label><label>Base currency<select value={organizationCurrency} onChange={e=>setOrganizationCurrency(e.target.value)}><option value="JMD">JMD — Jamaican Dollar</option><option value="USD">USD — US Dollar</option><option value="CAD">CAD — Canadian Dollar</option><option value="GBP">GBP — Pound Sterling</option></select></label>{workspaceError&&<div className="auth-error">{workspaceError}</div>}<button className="primary-button auth-submit" disabled={workspaceLoading||organizationName.trim().length<2} onClick={createOrganization}>{workspaceLoading?"Creating…":"Create business workspace"}</button><button className="auth-switch" onClick={signOut}>Sign out</button></div></div>;
  if(backendMode==="connected"&&workspaceError&&!organization)return <div className="auth-screen"><div className="auth-card"><h1>Workspace setup needed</h1><p>{workspaceError}</p><button className="auth-switch" onClick={signOut}>Sign out</button></div></div>;
  return <div className="shell">
    <aside className="sidebar">
      <div className="brand"><span className="brand-mark">tp</span><span><b>tikpoint</b><small>POINT OF SALE</small></span></div>
      <div className="store-switch"><span className="store-icon">N</span><span className="store-context"><b>{organization?.name ?? "Northstar Store"}</b><select aria-label="Active location" value={locationId} onChange={e=>{setShiftId("");setLocationId(e.target.value);setRegisterId("");}} disabled={!locationOptions.length}><option value="">Select location</option>{locationOptions.map(x=><option key={x.id} value={x.id}>{x.name}</option>)}</select><select aria-label="Active register" value={registerId} onChange={e=>{setShiftId("");setRegisterId(e.target.value);}} disabled={!registerOptions.length}><option value="">Select register</option>{registerOptions.map(x=><option key={x.id} value={x.id}>{x.name}</option>)}</select></span></div>
      <div className="nav-label">WORKSPACE</div>
      {["Checkout","Orders","Products","Inventory","Customers","Suppliers","Purchasing","Returns","Reports"].map((item,i)=><button key={item} className={active===item?"nav-item selected":"nav-item"} onClick={()=>{setActive(item);setNotice("");}}><span className="nav-icon">{["▦","↗","◇","▤","♙","♧","▣","↩","▥"][i]}</span>{item}</button>)}
      <div className="nav-label management-label">MANAGEMENT</div>
      {["Team & access","Settings","Help centre"].map((item,i)=><button key={item} className="nav-item" onClick={()=>item==="Settings"?setActive("Settings"):setNotice(`${item} is not yet available in this release.`)}><span className="nav-icon">{["♧","⚙","?"][i]}</span>{item}</button>)}
      <div className="sidebar-bottom"><div className="avatar">JD</div><span><b>{session?.user.email ?? "Demo Cashier"}</b><small>{organization?"Authenticated team member":"Demo operator"}</small></span><button aria-label="Account menu" className="more">···</button></div>
    </aside>
    <main className="main">
      <header className="topbar"><div><div className="eyebrow">{new Intl.DateTimeFormat("en-JM",{weekday:"long",day:"2-digit",month:"long",year:"numeric"}).format(new Date()).toUpperCase()}</div><h1>{active}</h1></div><div className="top-actions"><span className={backendMode==="connected"?"connection":"demo-pill"}><span className="dot"/> {backendMode==="connected"?"Live POS · "+(organization?.name ?? "connected"):"Demo workspace"}</span><button className="icon-button" aria-label="Notifications">♧<i/></button><div className="top-avatar">{session?.user.email?.slice(0,2).toUpperCase() ?? "JD"}</div></div></header>
      {!isOnline&&<div className="offline-banner">Offline — cached app shell only. Sales and inventory changes require a live connection.</div>}
      {notice&&<div className="notice" role="status"><span>{notice}</span>{lastReceipt&&<button className="print-link" onClick={()=>window.print()}>Print receipt</button>}<button onClick={()=>setNotice("")}>×</button></div>}
      {active==="Products"||active==="Inventory"?<section className="data-page">
        <div className="catalog-heading"><div><h2>{active==="Products"?"Product catalogue":"Stock on hand"}</h2><p>{active==="Products"?"Manage items, SKUs, barcodes and selling prices.":"Review stock and record controlled adjustments."}</p></div>{active==="Products"&&<button className="outline-button" onClick={()=>setShowProductForm(true)}>＋ Add product</button>}</div>
        <label className="search"><span>⌕</span><input value={query} onChange={e=>setQuery(e.target.value)} placeholder="Search by product, SKU or barcode..." /></label>
        <div className="data-table-wrap"><table className="data-table"><thead><tr>{(active==="Products"?["Product","SKU / Barcode","Category","Unit price","Tax","Status"]:["Product","SKU","On hand","Available","Action"]).map(h=><th key={h}>{h}</th>)}</tr></thead><tbody>
        {catalogProducts.filter(p=>(p.name+" "+p.sku+" "+(p.barcode??"")).toLowerCase().includes(query.toLowerCase())).map(p=><tr key={p.id}><td><b>{p.name}</b></td><td>{p.sku}{active==="Products"&&p.barcode&&<small>{p.barcode}</small>}</td>{active==="Products"?<><td>{p.category}</td><td>{money(p.price,p.currency??currency)}</td><td><span>{p.taxExempt?"Exempt":p.taxRateBpsOverride!=null?(p.taxRateBpsOverride/100).toFixed(2)+"% override":"Organization default"}</span>{["owner","admin","manager"].includes(organization?.role??"")&&<button className="table-action" onClick={()=>setTaxProductEditor({id:p.id,exempt:Boolean(p.taxExempt),rateInput:p.taxRateBpsOverride==null?"":(p.taxRateBpsOverride/100).toFixed(2)})}>Edit tax</button>}</td><td><span className="table-status">Active</span></td></>:<><td>{p.trackInventory===false?"—":(p.onHand ?? p.stock)}</td><td>{p.trackInventory===false?"Not tracked":p.stock}</td><td><button className="table-action" onClick={()=>{if(backendMode!=="connected"){setNotice("Demo mode — inventory changes are not saved.");return;}setAdjustProductId(p.id);}}>Adjust stock</button></td></>}</tr>)}
        </tbody></table></div>
        {catalogProducts.length===0&&<div className="no-results">No products yet. Add your first product to begin.</div>}
      </section>:active==="Orders"?<section className="data-page"><div className="catalog-heading"><div><h2>Sales & orders</h2><p>Recent sales recorded by your organization.</p></div></div><div className="data-table-wrap"><table className="data-table"><thead><tr><th>Receipt</th><th>Date</th><th>Status</th><th>Total</th><th>Actions</th></tr></thead><tbody>{sales.map(row=><tr key={row.id}><td><b>{row.receipt_number}</b></td><td>{new Date(row.created_at).toLocaleString()}</td><td><span className="table-status">{row.status.replace("_"," ")}</span></td><td>{money(fromMinor(Number(row.total_minor),row.currency),row.currency)}</td><td>{invoices.filter(invoice=>invoice.sale_id===row.id).map(invoice=><button key={invoice.id} className="table-action" onClick={()=>void viewInvoice(invoice)}>View invoice</button>)} {row.status==="paid"&&!invoices.some(invoice=>invoice.sale_id===row.id)&&<button className="table-action" disabled={operationBusy||!isOnline} onClick={()=>issueInvoice(row.id)}>Issue invoice</button>} {(row.status==="paid"||row.status==="refunded")&&<button className="table-action" onClick={()=>openReturn(row.id)}>Process return</button>}</td></tr>)}</tbody></table></div>{sales.length===0&&<div className="no-results">No sales recorded yet.</div>}</section>
      :active==="Customers"?<section className="data-page"><div className="catalog-heading"><div><h2>Customers</h2><p>Manage customer contacts for your business.</p></div><button className="outline-button" onClick={()=>setShowCustomerForm(true)}>＋ Add customer</button></div><div className="data-table-wrap"><table className="data-table"><thead><tr><th>Name</th><th>Email</th><th>Phone</th></tr></thead><tbody>{customers.map(row=><tr key={row.id}><td><b>{row.display_name}</b></td><td>{row.email??"—"}</td><td>{row.phone??"—"}</td></tr>)}</tbody></table></div>{customers.length===0&&<div className="no-results">No customers yet.</div>}</section>
      :active==="Suppliers"?<section className="data-page"><div className="catalog-heading"><div><h2>Suppliers</h2><p>Manage vendors and supplier contacts.</p></div><button className="outline-button" onClick={()=>setShowSupplierForm(true)}>＋ Add supplier</button></div><div className="data-table-wrap"><table className="data-table"><thead><tr><th>Supplier</th><th>Contact</th><th>Email</th><th>Phone</th></tr></thead><tbody>{suppliers.map(row=><tr key={row.id}><td><b>{row.name}</b></td><td>{row.contact_name??"—"}</td><td>{row.email??"—"}</td><td>{row.phone??"—"}</td></tr>)}</tbody></table></div>{suppliers.length===0&&<div className="no-results">No suppliers yet.</div>}</section>
      :active==="Purchasing"?<section className="data-page"><div className="catalog-heading"><div><h2>Purchase orders</h2><p>Track supplier orders and stock receiving.</p></div><button className="outline-button" onClick={()=>setShowPurchaseForm(true)}>＋ Create order</button></div><div className="data-table-wrap"><table className="data-table"><thead><tr><th>Order</th><th>Supplier reference</th><th>Created</th><th>Status</th><th>Total</th><th>Action</th></tr></thead><tbody>{purchaseOrders.map(row=><tr key={row.id}><td><b>{row.order_number}</b></td><td>{row.supplier_id.slice(0,8)}…</td><td>{new Date(row.created_at).toLocaleDateString()}</td><td><span className="table-status">{row.status.replace("_"," ")}</span></td><td>{money(fromMinor(Number(row.total_minor),row.currency),row.currency)}</td><td>{(row.status==="submitted"||row.status==="partially_received")&&<button className="table-action" onClick={()=>openReceive(row.id)}>Receive stock</button>}</td></tr>)}</tbody></table></div>{purchaseOrders.length===0&&<div className="no-results">No purchase orders yet.</div>}</section>
      :active==="Returns"?<section className="data-page"><div className="catalog-heading"><div><h2>Returns & refunds</h2><p>Review processed returns and refund states.</p></div></div><div className="data-table-wrap"><table className="data-table"><thead><tr><th>Receipt</th><th>Reason</th><th>Date</th><th>Status</th><th>Refund</th></tr></thead><tbody>{returns.map(row=><tr key={row.id}><td><b>{row.receipt_number}</b></td><td>{row.reason}</td><td>{new Date(row.created_at).toLocaleDateString()}</td><td><span className="table-status">{row.status}</span></td><td>{money(fromMinor(Number(row.refund_total_minor),currency),currency)}</td></tr>)}</tbody></table></div>{returns.length===0&&<div className="no-results">No returns recorded yet.</div>}</section>
      :active==="Reports"?<section className="data-page"><div className="catalog-heading"><div><h2>Sales performance</h2><p>Latest 1,000 recorded sales. Revenue is gross paid-sale value before refunds.</p></div><div className="report-actions"><label>Period<select value={reportPeriod} onChange={e=>setReportPeriod(e.target.value)}><option value="7">Last 7 days</option><option value="30">Last 30 days</option><option value="90">Last 90 days</option><option value="all">All loaded sales</option></select></label><button className="outline-button" onClick={()=>{const rows=[["Receipt","Created at","Status","Currency","Subtotal minor","Tax minor","Discount minor","Total minor"],...reportSales.map(x=>[x.receipt_number,x.created_at,x.status,x.currency,x.subtotal_minor,x.tax_minor,x.discount_minor,x.total_minor])];const csv=rows.map(row=>row.map(value=>String(value??"").replace(/"/g,'""')).map(value=>'"'+value+'"').join(",")).join("\r\n");const blob=new Blob([csv],{type:"text/csv;charset=utf-8"});const url=URL.createObjectURL(blob);const link=document.createElement("a");link.href=url;link.download="tikpoint-sales-report.csv";link.click();window.setTimeout(()=>URL.revokeObjectURL(url),1000);}}>Export CSV</button></div></div><div className="report-cards"><div><small>Recorded sales</small><strong>{reportSales.length}</strong></div><div><small>Paid sales</small><strong>{reportPaid.length}</strong></div><div><small>Pending payments</small><strong>{reportSales.filter(x=>x.status==="pending_payment").length}</strong></div><div><small>Gross paid-sale value</small><strong>{money(reportPaid.reduce((sum,x)=>sum+fromMinor(Number(x.total_minor),x.currency),0),currency)}</strong></div><div><small>Average paid ticket</small><strong>{money(reportPaid.length?reportPaid.reduce((sum,x)=>sum+fromMinor(Number(x.total_minor),x.currency),0)/reportPaid.length:0,currency)}</strong></div><div><small>Tax recorded</small><strong>{money(reportPaid.reduce((sum,x)=>sum+fromMinor(Number(x.tax_minor),x.currency),0),currency)}</strong></div><div><small>Discounts recorded</small><strong>{money(reportPaid.reduce((sum,x)=>sum+fromMinor(Number(x.discount_minor),x.currency),0),currency)}</strong></div><div><small>Fully refunded sales</small><strong>{reportSales.filter(x=>x.status==="refunded").length}</strong></div></div><div className="report-table-wrap"><h3>Daily sales activity</h3><div className="data-table-wrap"><table className="data-table"><thead><tr><th>Date</th><th>Transactions</th><th>Paid transactions</th><th>Gross paid value</th></tr></thead><tbody>{reportDaily.map(row=><tr key={row.day}><td>{row.day}</td><td>{row.count}</td><td>{row.paidCount}</td><td>{money(row.paidValue,currency)}</td></tr>)}</tbody></table></div>{reportSales.length===0&&<div className="no-results">No sales in this reporting period.</div>}</div></section>
      :active==="Team & access"?<section className="data-page"><div className="catalog-heading"><div><h2>Team & access</h2><p>Manage POS roles for people who already have a TIKORA account.</p></div></div>{!["owner","admin","manager"].includes(organization?.role??"")&&<p className="auth-error">Your current role cannot view or manage the organization team. Contact an owner or administrator.</p>}{["owner","admin","manager"].includes(organization?.role??"")&&<div className="modal-card"><h3>Add an existing team member</h3><p>Enter the email address on their existing TIKORA account. This does not send an email invitation.</p><div className="modal-grid"><label>Account email<input type="email" value={teamEmail} onChange={e=>setTeamEmail(e.target.value)} placeholder="person@example.com"/></label><label>POS role<select value={teamRole} onChange={e=>setTeamRole(e.target.value)}>{(organization?.role==="owner"?["admin","manager","cashier","inventory"]:organization?.role==="admin"?["manager","cashier","inventory"]:["cashier","inventory"]).map(role=><option key={role} value={role}>{role[0].toUpperCase()+role.slice(1)}</option>)}</select></label></div><div className="modal-actions"><button className="primary-button" disabled={operationBusy||!isOnline||!teamEmail.includes("@")} onClick={addTeamMember}>{operationBusy?"Saving…":"Add team member"}</button></div></div>}<div className="data-table-wrap"><table className="data-table"><thead><tr><th>Account</th><th>Role</th><th>Joined</th><th>Access</th></tr></thead><tbody>{teamMembers.map(member=>{const canManage=organization?.role==="owner"?member.role!=="owner":organization?.role==="admin"?["manager","cashier","inventory"].includes(member.role):organization?.role==="manager"?["cashier","inventory"].includes(member.role):false;const options=organization?.role==="owner"?["admin","manager","cashier","inventory"]:organization?.role==="admin"?["manager","cashier","inventory"]:["cashier","inventory"];return <tr key={member.user_id}><td><b>{member.email??member.user_id}</b><small>{member.user_id.slice(0,8)}…</small></td><td>{canManage?<select value={member.role} disabled={operationBusy||!isOnline} onChange={e=>void updateTeamRole(member.user_id,e.target.value)}>{[member.role,...options.filter(x=>x!==member.role)].map(role=><option key={role} value={role}>{role[0].toUpperCase()+role.slice(1)}</option>)}</select>:<span className="table-status">{member.role}</span>}</td><td>{new Date(member.joined_at).toLocaleDateString()}</td><td>{canManage?<button className="table-action" disabled={operationBusy||!isOnline} onClick={()=>void removeTeamMember(member.user_id)}>Remove</button>:<span className="table-status">Protected</span>}</td></tr>})}</tbody></table></div>{teamMembers.length===0&&<div className="no-results">No team members are available to display.</div>}<p className="secure-note">Owner access is protected and cannot be removed or changed here. Owners can assign admin, manager, cashier and inventory roles; admins and managers have narrower permissions. Email invitations and acceptance links are not enabled yet.</p></section>
      :active==="Settings"?<section className="data-page"><div className="catalog-heading"><div><h2>Business tax settings</h2><p>Configure the tax rule applied to new transactions. Existing sales and invoices keep their original tax snapshots.</p></div></div><div className="modal-card"><div className="modal-grid"><label className="restock-choice"><input type="checkbox" checked={taxConfig.enabled} disabled={!["owner","admin","manager"].includes(organization?.role??"")||!isOnline} onChange={e=>setTaxConfig({...taxConfig,enabled:e.target.checked})}/> Enable tax on new sales</label><label>Tax label<input maxLength={40} value={taxConfig.label} disabled={!["owner","admin","manager"].includes(organization?.role??"")||!isOnline} onChange={e=>setTaxConfig({...taxConfig,label:e.target.value})}/></label><label>Tax rate (%)<input type="number" min="0" max="100" step="0.01" value={taxRateInput} disabled={!["owner","admin","manager"].includes(organization?.role??"")||!isOnline} onChange={e=>{setTaxRateInput(e.target.value);const rate=Number(e.target.value);if(Number.isFinite(rate)&&rate>=0&&rate<=100)setTaxConfig({...taxConfig,rateBps:Math.round(rate*100)});}}/></label><label>Price treatment<select value={taxConfig.mode} disabled={!["owner","admin","manager"].includes(organization?.role??"")||!isOnline} onChange={e=>setTaxConfig({...taxConfig,mode:e.target.value as "exclusive"|"inclusive"})}><option value="exclusive">Add tax to listed prices</option><option value="inclusive">Tax is included in listed prices</option></select></label></div><p className="secure-note">The default is disabled at 0%. TikPoint does not assume a statutory tax rate. Confirm the correct rate, exemptions, and pricing treatment with your tax authority or accountant before enabling this setting.</p>{!["owner","admin","manager"].includes(organization?.role??"")&&<p className="auth-error">Only an owner, admin or manager can change tax settings. Your current role is {organization?.role??"unknown"}.</p>}<div className="modal-actions"><button className="primary-button" disabled={operationBusy||!isOnline||!["owner","admin","manager"].includes(organization?.role??"")} onClick={updateTaxSettings}>{operationBusy?"Saving…":"Save tax settings"}</button></div></div></section>
      :active!=="Checkout"?<section className="empty-workspace"><div className="empty-symbol">✦</div><h2>{active} workspace</h2><p>This module is scaffolded; its live workflows will be completed after checkout and inventory foundations.</p><button className="primary-button" onClick={()=>setActive("Checkout")}>Return to checkout</button></section>:
      <div className="workspace">
        <section className="catalog">
          <div className="catalog-heading"><div><h2>Product catalogue</h2><p>Select an item to add it to the current basket.</p></div><button className="outline-button" onClick={()=>{setActive("Products");setShowProductForm(true);}}>＋ Add product</button></div>
          <label className="search"><span>⌕</span><input value={query} onChange={e=>setQuery(e.target.value)} placeholder="Search products or scan barcode..." /><kbd>⌘ K</kbd></label>
          <div className="category-row">{categories.map(c=><button key={c} onClick={()=>setCategory(c)} className={category===c?"category active":"category"}>{c}</button>)}</div>
          <div className="product-grid">{visible.map(p=><button className="product-card" key={p.id} onClick={()=>add(p)}><span className="product-art" style={{background:p.color}}><span>{p.mark}</span><small>＋</small></span><span className="product-meta"><b>{p.name}</b><small>{p.sku} · {(p.trackInventory??true) ? p.stock+" available" : "Not tracked"}</small><strong>{money(p.price,p.currency ?? currency)}</strong></span></button>)}</div>
          {visible.length===0&&<div className="no-results">No products match that search.</div>}
          <div className="catalog-foot"><span>Showing {visible.length} {backendMode==="connected"?"live":"demo"} products</span><span>Prices shown in {currency}</span></div>
        </section>
        <aside className="cart-panel">
          <div className="cart-title"><div><h2>Current sale</h2><p>{registerName || "Register 01"} <span>·</span> {shiftId?"Shift open":"Shift closed"}</p></div>{backendMode==="connected"&&shiftId&&<button className="table-action" onClick={()=>setShowCloseShift(true)}>Close shift</button>}</div>
          <div className="sale-id"><span>SALE DRAFT</span><b>#DRAFT</b></div>
          {backendMode==="connected"&&!shiftId&&<div className="shift-gate"><b>Register is closed</b><p>Open a cash drawer shift before recording sales.</p><label>Opening float ({currency})<input type="number" min="0" step="0.01" value={openingFloat} onChange={e=>setOpeningFloat(e.target.value)} /></label><button className="primary-button" disabled={operationBusy||Number(openingFloat)<0} onClick={openShift}>{operationBusy?"Opening…":"Open register"}</button></div>}
          <div className="cart-lines">{cart.length===0?<div className="cart-empty"><div className="basket-icon">⌑</div><b>Your basket is empty</b><p>Choose products from the catalogue to get started.</p></div>:cart.map(line=><div className="cart-line" key={line.product.id}><span className="line-art" style={{background:line.product.color}}>{line.product.mark}</span><span className="line-info"><b>{line.product.name}</b><small>{money(line.product.price,line.product.currency ?? currency)} each</small><span className="qty"><button onClick={()=>adjust(line.product.id,-1)} aria-label={`Decrease ${line.product.name}`}>−</button><b>{line.quantity}</b><button onClick={()=>adjust(line.product.id,1)} aria-label={`Increase ${line.product.name}`}>＋</button></span></span><strong>{money(line.product.price*line.quantity,line.product.currency ?? currency)}</strong></div>)}</div>
          <div className="customer-picker"><span>♙</span><select value={selectedCustomerId} onChange={e=>setSelectedCustomerId(e.target.value)}><option value="">Walk-in customer</option>{customers.map(c=><option key={c.id} value={c.id}>{c.display_name}</option>)}</select><button onClick={()=>{setActive("Customers");setShowCustomerForm(true);}}>＋</button></div>
          <div className="totals"><div><span>Subtotal · {count} items</span><b>{money(fromMinor(checkoutSubtotalMinor,currency),currency)}</b></div><div><span>{taxConfig.enabled?taxConfig.label+` (${(taxConfig.rateBps/100).toFixed(2)}%)`+(taxConfig.mode==="inclusive"?" · included":""):"Tax not configured"}</span><b>{money(fromMinor(checkoutTaxMinor,currency),currency)}</b></div><div className="grand"><span>Total due</span><strong>{money(fromMinor(checkoutTotalMinor,currency),currency)}</strong></div></div>
          <button className="charge-button" onClick={completePreview} disabled={!cart.length||(backendMode==="connected"&&(!shiftId||!isOnline||workspaceLoading))}>{backendMode==="connected"?"Record cash payment":"Continue to payment"} <span>→</span></button>
          <div className="secure-note"><span>◈</span> {backendMode==="connected"?"Cash sale is recorded securely · Card provider setup required":"Demo only · No payment is collected"}</div>
        </aside>
      </div>}
      {showPurchaseForm&&<div className="modal-backdrop"><div className="modal-card"><div className="modal-heading"><h2>Create purchase order</h2><button onClick={()=>setShowPurchaseForm(false)}>×</button></div><p>Choose a supplier and a product line. Stock changes only when quantities are received.</p><div className="modal-grid"><label>Supplier<select value={purchaseForm.supplierId} onChange={e=>setPurchaseForm({...purchaseForm,supplierId:e.target.value})}><option value="">Select supplier</option>{suppliers.map(x=><option key={x.id} value={x.id}>{x.name}</option>)}</select></label><label>Product<select value={purchaseForm.productId} onChange={e=>setPurchaseForm({...purchaseForm,productId:e.target.value})}><option value="">Select product</option>{catalogProducts.map(x=><option key={x.id} value={x.id}>{x.name} · {x.sku}</option>)}</select></label><label>Quantity<input type="number" min="0.001" step="0.001" value={purchaseForm.quantity} onChange={e=>setPurchaseForm({...purchaseForm,quantity:e.target.value})} /></label><label>Unit cost ({currency})<input type="number" min="0" step="0.01" value={purchaseForm.unitCost} onChange={e=>setPurchaseForm({...purchaseForm,unitCost:e.target.value})} /></label></div><div className="modal-actions"><button className="outline-button" onClick={()=>setShowPurchaseForm(false)}>Cancel</button><button className="primary-button" disabled={operationBusy||!purchaseForm.supplierId||!purchaseForm.productId||Number(purchaseForm.quantity)<=0||Number(purchaseForm.unitCost)<0} onClick={createPurchaseOrder}>{operationBusy?"Creating…":"Create order"}</button></div></div></div>}
      {receivePoId&&<div className="modal-backdrop"><div className="modal-card"><div className="modal-heading"><h2>Receive purchase order</h2><button onClick={()=>setReceivePoId("")}>×</button></div><p>Record the quantity physically received. TikPoint updates available stock and the purchase ledger.</p><div className="modal-grid"><label>Order line<select value={receiveLineId} onChange={e=>{setReceiveLineId(e.target.value);const line=receiveLines.find(x=>x.id===e.target.value);if(line)setReceiveQuantity(String(line.quantity_ordered-line.quantity_received));}}>{receiveLines.map(x=><option key={x.id} value={x.id}>{x.sku} · {x.quantity_ordered-x.quantity_received} outstanding</option>)}</select></label><label>Quantity received<input type="number" min="0.001" step="0.001" value={receiveQuantity} onChange={e=>setReceiveQuantity(e.target.value)} /></label></div><div className="modal-actions"><button className="outline-button" onClick={()=>setReceivePoId("")}>Cancel</button><button className="primary-button" disabled={operationBusy||Number(receiveQuantity)<=0} onClick={receivePurchaseOrder}>{operationBusy?"Saving…":"Record receipt"}</button></div></div></div>}
      {selectedInvoice&&<div className="modal-backdrop"><div className="modal-card invoice-document"><div className="modal-heading"><div><h2>Invoice {selectedInvoice.invoice_number}</h2><p>Issued {new Date(selectedInvoice.issued_at).toLocaleString()}</p></div><button className="no-print" onClick={()=>setSelectedInvoice(null)}>×</button></div>{invoiceLoading?<p>Loading invoice details…</p>:<><div className="invoice-parties"><div><small>FROM</small><b>{organization?.name ?? "Business"}</b></div><div><small>BILL TO</small><b>{selectedInvoice.customer_name}</b><span>{selectedInvoice.customer_email ?? ""}</span><span>{selectedInvoice.customer_phone ?? ""}</span></div></div><div className="data-table-wrap"><table className="data-table"><thead><tr><th>Item</th><th>SKU</th><th>Qty</th><th>Unit price</th><th>Amount</th></tr></thead><tbody>{invoiceItems.map(item=><tr key={item.id}><td><b>{item.name_snapshot}</b></td><td>{item.sku_snapshot}</td><td>{item.quantity}</td><td>{money(fromMinor(Number(item.unit_price_minor),selectedInvoice.currency),selectedInvoice.currency)}</td><td>{money(fromMinor(Number(item.line_total_minor),selectedInvoice.currency),selectedInvoice.currency)}<small>{item.tax_label_snapshot}{item.tax_mode_snapshot==="inclusive"?" (included)":""}: {money(fromMinor(Number(item.tax_minor),selectedInvoice.currency),selectedInvoice.currency)}</small></td></tr>)}</tbody></table></div><div className="invoice-totals"><div><span>Subtotal {selectedInvoice.tax_mode_snapshot==="inclusive"?"(tax included)":""}</span><b>{money(fromMinor(Number(selectedInvoice.subtotal_minor),selectedInvoice.currency),selectedInvoice.currency)}</b></div><div><span>{selectedInvoice.tax_label_snapshot} {selectedInvoice.tax_mode_snapshot==="inclusive"?"(included)":""}</span><b>{money(fromMinor(Number(selectedInvoice.tax_minor),selectedInvoice.currency),selectedInvoice.currency)}</b></div><div><span>Discount</span><b>{money(fromMinor(Number(selectedInvoice.discount_minor),selectedInvoice.currency),selectedInvoice.currency)}</b></div><div className="grand"><span>Total</span><b>{money(fromMinor(Number(selectedInvoice.total_minor),selectedInvoice.currency),selectedInvoice.currency)}</b></div></div><div className="modal-actions no-print"><button className="outline-button" onClick={()=>setSelectedInvoice(null)}>Close</button><button className="primary-button" onClick={()=>window.print()}>Print invoice</button></div></>}</div></div>}
      {lastReceipt&&<div className="receipt-print"><div className="receipt-brand">tikpoint POS</div><p>SALES RECEIPT</p><p>{lastReceipt.receiptNumber}</p><p>{new Date(lastReceipt.createdAt).toLocaleString()}</p><hr/>{lastReceipt.lines.map((line,i)=><div className="receipt-line" key={i}><span>{line.name} × {line.quantity}</span><b>{money(line.unitPrice*line.quantity,lastReceipt.currency)}</b></div>)}<hr/><div className="receipt-line"><span>Subtotal {lastReceipt.taxMode==="inclusive"?"(tax included)":""}</span><b>{money(lastReceipt.subtotal,lastReceipt.currency)}</b></div><div className="receipt-line"><span>{lastReceipt.taxLabel} {lastReceipt.taxMode==="inclusive"?"(included)":""}</span><b>{money(lastReceipt.tax,lastReceipt.currency)}</b></div><div className="receipt-total"><span>TOTAL PAID</span><b>{money(lastReceipt.total,lastReceipt.currency)}</b></div><p className="receipt-thanks">Thank you for shopping with us.</p></div>}
      {showReturnForm&&<div className="modal-backdrop"><div className="modal-card"><div className="modal-heading"><h2>Process return</h2><button onClick={()=>setShowReturnForm(false)}>×</button></div><p>Returned stock is added back only when restocking is selected. Electronic refunds remain pending provider confirmation.</p><div className="modal-grid"><label>Sale item<select value={returnForm.saleItemId} onChange={e=>setReturnForm({...returnForm,saleItemId:e.target.value})}>{returnItems.map(x=><option key={x.id} value={x.id}>{x.name} · sold {x.quantity}</option>)}</select></label><label>Return quantity<input type="number" min="0.001" step="0.001" value={returnForm.quantity} onChange={e=>setReturnForm({...returnForm,quantity:e.target.value})} /></label><label>Refund method<select value={returnForm.method} onChange={e=>setReturnForm({...returnForm,method:e.target.value})}><option value="cash">Cash</option><option value="card">Card</option><option value="wallet">Wallet</option><option value="other">Other</option></select></label><label>Reason<input value={returnForm.reason} onChange={e=>setReturnForm({...returnForm,reason:e.target.value})} /></label></div><label className="restock-choice"><input type="checkbox" checked={returnForm.restock} onChange={e=>setReturnForm({...returnForm,restock:e.target.checked})} /> Restock returned items</label><div className="modal-actions"><button className="outline-button" onClick={()=>setShowReturnForm(false)}>Cancel</button><button className="primary-button" disabled={operationBusy||!returnForm.saleItemId||Number(returnForm.quantity)<=0||returnForm.reason.trim().length<3} onClick={processReturn}>{operationBusy?"Processing…":"Process return"}</button></div></div></div>}
      {showCustomerForm&&<div className="modal-backdrop"><div className="modal-card"><div className="modal-heading"><h2>Add customer</h2><button onClick={()=>setShowCustomerForm(false)}>×</button></div><div className="modal-grid"><label>Customer name<input value={customerForm.name} onChange={e=>setCustomerForm({...customerForm,name:e.target.value})} /></label><label>Email<input type="email" value={customerForm.email} onChange={e=>setCustomerForm({...customerForm,email:e.target.value})} /></label><label>Phone<input value={customerForm.phone} onChange={e=>setCustomerForm({...customerForm,phone:e.target.value})} /></label></div><div className="modal-actions"><button className="outline-button" onClick={()=>setShowCustomerForm(false)}>Cancel</button><button className="primary-button" disabled={operationBusy||!customerForm.name.trim()} onClick={createCustomer}>{operationBusy?"Saving…":"Save customer"}</button></div></div></div>}
      {showSupplierForm&&<div className="modal-backdrop"><div className="modal-card"><div className="modal-heading"><h2>Add supplier</h2><button onClick={()=>setShowSupplierForm(false)}>×</button></div><div className="modal-grid"><label>Supplier name<input value={supplierForm.name} onChange={e=>setSupplierForm({...supplierForm,name:e.target.value})} /></label><label>Contact name<input value={supplierForm.contact} onChange={e=>setSupplierForm({...supplierForm,contact:e.target.value})} /></label><label>Email<input type="email" value={supplierForm.email} onChange={e=>setSupplierForm({...supplierForm,email:e.target.value})} /></label><label>Phone<input value={supplierForm.phone} onChange={e=>setSupplierForm({...supplierForm,phone:e.target.value})} /></label><label>Tax reference<input value={supplierForm.tax} onChange={e=>setSupplierForm({...supplierForm,tax:e.target.value})} /></label></div><div className="modal-actions"><button className="outline-button" onClick={()=>setShowSupplierForm(false)}>Cancel</button><button className="primary-button" disabled={operationBusy||!supplierForm.name.trim()} onClick={createSupplier}>{operationBusy?"Saving…":"Save supplier"}</button></div></div></div>}
      {showCloseShift&&<div className="modal-backdrop"><div className="modal-card"><div className="modal-heading"><h2>Close register shift</h2><button onClick={()=>setShowCloseShift(false)}>×</button></div><p>Count the cash in the drawer. TikPoint will calculate expected cash and variance from recorded sales and cash movements.</p><div className="modal-grid"><label>Counted cash ({currency})<input type="number" min="0" step="0.01" value={countedCash} onChange={e=>setCountedCash(e.target.value)} /></label></div><div className="modal-actions"><button className="outline-button" onClick={()=>setShowCloseShift(false)}>Cancel</button><button className="primary-button" disabled={operationBusy||countedCash===""||Number(countedCash)<0} onClick={closeShift}>{operationBusy?"Closing…":"Close and reconcile"}</button></div></div></div>}
      {showProductForm&&<div className="modal-backdrop"><div className="modal-card"><div className="modal-heading"><h2>Add product</h2><button onClick={()=>setShowProductForm(false)}>×</button></div><p>Create a catalogue item and record its opening stock.</p><div className="modal-grid"><label>Product name<input value={productForm.name} onChange={e=>setProductForm({...productForm,name:e.target.value})} /></label><label>SKU<input value={productForm.sku} onChange={e=>setProductForm({...productForm,sku:e.target.value})} /></label><label>Barcode<input value={productForm.barcode} onChange={e=>setProductForm({...productForm,barcode:e.target.value})} /></label><label>Category<select value={productForm.category} onChange={e=>setProductForm({...productForm,category:e.target.value})}>{categories.filter(x=>x!=="All items").map(x=><option key={x}>{x}</option>)}</select></label><label>Unit price ({currency})<input type="number" min="0" step="0.01" value={productForm.price} onChange={e=>setProductForm({...productForm,price:e.target.value})} /></label><label>Opening quantity<input type="number" min="0" step="0.001" value={productForm.quantity} onChange={e=>setProductForm({...productForm,quantity:e.target.value})} /></label><label className="restock-choice"><input type="checkbox" checked={productForm.taxExempt} disabled={!["owner","admin","manager"].includes(organization?.role??"")} onChange={e=>setProductForm({...productForm,taxExempt:e.target.checked,taxRateOverride:e.target.checked?"":productForm.taxRateOverride})}/> Tax-exempt product</label><label>Product tax rate override (%)<input type="number" min="0" max="100" step="0.01" disabled={productForm.taxExempt||!["owner","admin","manager"].includes(organization?.role??"")} value={productForm.taxRateOverride} onChange={e=>setProductForm({...productForm,taxRateOverride:e.target.value})} placeholder="Use organization default" /></label></div><div className="modal-actions"><button className="outline-button" onClick={()=>setShowProductForm(false)}>Cancel</button><button className="primary-button" disabled={operationBusy||!productForm.name.trim()||!productForm.sku.trim()||productForm.price===""} onClick={createProduct}>{operationBusy?"Saving…":"Save product"}</button></div></div></div>}
      {taxProductEditor&&<div className="modal-backdrop"><div className="modal-card"><div className="modal-heading"><h2>Edit product tax</h2><button onClick={()=>setTaxProductEditor(null)}>×</button></div><p>{catalogProducts.find(p=>p.id===taxProductEditor.id)?.name??"Product"} · applies to future sales only.</p><div className="modal-grid"><label className="restock-choice"><input type="checkbox" checked={taxProductEditor.exempt} onChange={e=>setTaxProductEditor({...taxProductEditor,exempt:e.target.checked,rateInput:e.target.checked?"":taxProductEditor.rateInput})}/> Tax-exempt product</label><label>Product tax rate override (%)<input type="number" min="0" max="100" step="0.01" disabled={taxProductEditor.exempt} value={taxProductEditor.rateInput} onChange={e=>setTaxProductEditor({...taxProductEditor,rateInput:e.target.value})} placeholder="Use organization default"/></label></div><div className="modal-actions"><button className="outline-button" onClick={()=>setTaxProductEditor(null)}>Cancel</button><button className="primary-button" disabled={operationBusy||!isOnline} onClick={saveProductTaxSettings}>{operationBusy?"Saving…":"Save tax treatment"}</button></div></div></div>}
      {adjustProductId&&<div className="modal-backdrop"><div className="modal-card"><div className="modal-heading"><h2>Adjust stock</h2><button onClick={()=>setAdjustProductId("")}>×</button></div><p>{catalogProducts.find(p=>p.id===adjustProductId)?.name ?? "Product"}</p><div className="modal-grid"><label>Quantity change (+ or −)<input type="number" step="0.001" value={adjustForm.delta} onChange={e=>setAdjustForm({...adjustForm,delta:e.target.value})} placeholder="e.g. 5 or -2" /></label><label>Reason<input value={adjustForm.reason} onChange={e=>setAdjustForm({...adjustForm,reason:e.target.value})} placeholder="Stock count correction" /></label></div><div className="modal-actions"><button className="outline-button" onClick={()=>setAdjustProductId("")}>Cancel</button><button className="primary-button" disabled={operationBusy||!adjustForm.delta||Number(adjustForm.delta)===0||adjustForm.reason.trim().length<3} onClick={adjustInventory}>{operationBusy?"Saving…":"Record adjustment"}</button></div></div></div>}
      <footer className="footer"><span>© 2026 TikPoint POS</span><span><i className="dot"/> {backendMode==="connected"?"Connected organization data":"Demo changes are local only"}</span></footer>
    </main>
  </div>;
}
