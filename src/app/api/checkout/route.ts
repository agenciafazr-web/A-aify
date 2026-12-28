import {createClient} from '@supabase/supabase-js';
import {NextResponse} from 'next/server';
export async function POST(req:Request){
 const url=process.env.NEXT_PUBLIC_SUPABASE_URL,key=process.env.SUPABASE_SERVICE_ROLE_KEY;
 if(!url||!key)return NextResponse.json({error:'Checkout indisponível'},{status:503});
 try{const raw=await req.text();if(raw.length>60000)return NextResponse.json({error:'Pedido muito grande'},{status:413});const {slug,body}=JSON.parse(raw);if(typeof slug!=='string'||!body||typeof body!=='object')return NextResponse.json({error:'Pedido inválido'},{status:400});
 const db=createClient(url,key,{auth:{persistSession:false,autoRefreshToken:false}});const {data,error}=await db.rpc('submit_catalog_order',{p_slug:slug,p_body:body});if(error||!data)return NextResponse.json({error:'Pedido inválido ou indisponível'},{status:400});return NextResponse.json({id:data});
 }catch{return NextResponse.json({error:'Pedido inválido'},{status:400})}
}
