import { useMemo, useState } from "react";
import { backendMode } from "./lib/supabase";

type Product = { id: string; name: string; sku: string; category: string; price: number; stock: number; color: string; mark: string };
type CartLine = { product: Product; quantity: number };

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
const money = (value:number) => new Intl.NumberFormat("en-JM",{style:"currency",currency:"JMD",maximumFractionDigits:0}).format(value);

export default function App() {
  const [category,setCategory] = useState("All items");
  const [query,setQuery] = useState("");
  const [cart,setCart] = useState<CartLine[]>([]);
  const [notice,setNotice] = useState("");
  const [active,setActive] = useState("Checkout");
  const categories = ["All items","Apparel","Footwear","Accessories","Electronics","Home"];
  const visible = useMemo(()=>products.filter(p=>(category==="All items"||p.category===category)&&`${p.name} ${p.sku}`.toLowerCase().includes(query.toLowerCase())),[category,query]);
  const count = cart.reduce((sum,line)=>sum+line.quantity,0);
  const subtotal = cart.reduce((sum,line)=>sum+line.product.price*line.quantity,0);
  const add = (product:Product) => { setNotice(""); setCart(current=>{const found=current.find(x=>x.product.id===product.id);return found?current.map(x=>x.product.id===product.id?{...x,quantity:x.quantity+1}:x):[...current,{product,quantity:1}];}); };
  const adjust = (id:string,delta:number) => setCart(current=>current.map(x=>x.product.id===id?{...x,quantity:x.quantity+delta}:x).filter(x=>x.quantity>0));
  const completePreview = () => setNotice("Demo mode — this basket was not recorded as a sale. Connect the trusted checkout service before accepting payments.");
  return <div className="shell">
    <aside className="sidebar">
      <div className="brand"><span className="brand-mark">tp</span><span><b>tikpoint</b><small>POINT OF SALE</small></span></div>
      <div className="store-switch"><span className="store-icon">N</span><span><b>Northstar Store</b><small>Kingston · Main branch</small></span><span className="chevron">⌄</span></div>
      <div className="nav-label">WORKSPACE</div>
      {["Checkout","Orders","Products","Inventory","Customers","Reports"].map((item,i)=><button key={item} className={active===item?"nav-item selected":"nav-item"} onClick={()=>{setActive(item);setNotice(item==="Checkout"?"":`${item} workspace preview — connect your organization backend to load live records.`);}}><span className="nav-icon">{["▦","↗","◇","▤","♙","▥"][i]}</span>{item}{item==="Orders"&&<i>4</i>}</button>)}
      <div className="nav-label management-label">MANAGEMENT</div>
      {["Team & access","Settings","Help centre"].map((item,i)=><button key={item} className="nav-item" onClick={()=>setNotice(`${item} is available after organization setup.`)}><span className="nav-icon">{["♧","⚙","?"][i]}</span>{item}</button>)}
      <div className="sidebar-bottom"><div className="avatar">JD</div><span><b>Jordan Davis</b><small>Store manager</small></span><button aria-label="Account menu" className="more">···</button></div>
    </aside>
    <main className="main">
      <header className="topbar"><div><div className="eyebrow">TUESDAY, 29 DECEMBER 2026</div><h1>{active}</h1></div><div className="top-actions"><span className={backendMode==="connected"?"connection":"demo-pill"}><span className="dot"/> {backendMode==="connected"?"Backend configured · demo data":"Demo workspace"}</span><button className="icon-button" aria-label="Notifications">♧<i/></button><div className="top-avatar">JD</div></div></header>
      {notice&&<div className="notice" role="status"><span>{notice}</span><button onClick={()=>setNotice("")}>×</button></div>}
      {active!=="Checkout"?<section className="empty-workspace"><div className="empty-symbol">✦</div><h2>{active} workspace</h2><p>This area is scaffolded for the connected TikPoint organization. Live records will appear after authentication and backend setup.</p><button className="primary-button" onClick={()=>setActive("Checkout")}>Return to checkout</button></section>:
      <div className="workspace">
        <section className="catalog">
          <div className="catalog-heading"><div><h2>Product catalogue</h2><p>Select an item to add it to the current basket.</p></div><button className="outline-button" onClick={()=>setNotice("Product creation requires an authenticated manager account.")}>＋ Add product</button></div>
          <label className="search"><span>⌕</span><input value={query} onChange={e=>setQuery(e.target.value)} placeholder="Search products or scan barcode..." /><kbd>⌘ K</kbd></label>
          <div className="category-row">{categories.map(c=><button key={c} onClick={()=>setCategory(c)} className={category===c?"category active":"category"}>{c}</button>)}</div>
          <div className="product-grid">{visible.map(p=><button className="product-card" key={p.id} onClick={()=>add(p)}><span className="product-art" style={{background:p.color}}><span>{p.mark}</span><small>＋</small></span><span className="product-meta"><b>{p.name}</b><small>{p.sku} · {p.stock} in stock</small><strong>{money(p.price)}</strong></span></button>)}</div>
          {visible.length===0&&<div className="no-results">No products match that search.</div>}
          <div className="catalog-foot"><span>Showing {visible.length} of {products.length} demo products</span><span>Prices shown in JMD</span></div>
        </section>
        <aside className="cart-panel">
          <div className="cart-title"><div><h2>Current sale</h2><p>Register 01 <span>·</span> Walk-in customer</p></div><button className="more" aria-label="More sale options">···</button></div>
          <div className="sale-id"><span>SALE DRAFT</span><b>#TP-000128</b></div>
          <div className="cart-lines">{cart.length===0?<div className="cart-empty"><div className="basket-icon">⌑</div><b>Your basket is empty</b><p>Choose products from the catalogue to get started.</p></div>:cart.map(line=><div className="cart-line" key={line.product.id}><span className="line-art" style={{background:line.product.color}}>{line.product.mark}</span><span className="line-info"><b>{line.product.name}</b><small>{money(line.product.price)} each</small><span className="qty"><button onClick={()=>adjust(line.product.id,-1)} aria-label={`Decrease ${line.product.name}`}>−</button><b>{line.quantity}</b><button onClick={()=>adjust(line.product.id,1)} aria-label={`Increase ${line.product.name}`}>＋</button></span></span><strong>{money(line.product.price*line.quantity)}</strong></div>)}</div>
          <button className="customer-button" onClick={()=>setNotice("Customer selection will be enabled after backend authentication.")}><span>♙</span> Add customer <b>＋</b></button>
          <div className="totals"><div><span>Subtotal · {count} items</span><b>{money(subtotal)}</b></div><div><span>Tax</span><button onClick={()=>setNotice("Tax rules must be configured for your business jurisdiction.")}>Configure tax</button></div><div className="grand"><span>Total due</span><strong>{money(subtotal)}</strong></div></div>
          <button className="charge-button" onClick={completePreview} disabled={!cart.length}>Continue to payment <span>→</span></button>
          <div className="secure-note"><span>◈</span> Secure checkout becomes available after setup</div>
        </aside>
      </div>}
      <footer className="footer"><span>© 2026 TikPoint POS</span><span><i className="dot"/> All changes in this preview are local only</span></footer>
    </main>
  </div>;
}
