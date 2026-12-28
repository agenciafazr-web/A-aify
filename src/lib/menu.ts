export type Ingredient={id:string;name:string;priceCents:number;color:string;unitsMl:number};
export const sizes=[{name:'300 ml',capacityMl:300,priceCents:1190},{name:'500 ml',capacityMl:500,priceCents:1690},{name:'700 ml',capacityMl:700,priceCents:2190}];
export const ingredients:Ingredient[]=[
{id:'acai',name:'Açaí',priceCents:0,color:'#54244e',unitsMl:90},
{id:'leite',name:'Leite em pó',priceCents:200,color:'#f2e8c7',unitsMl:35},
{id:'morango',name:'Morango',priceCents:300,color:'#dc4555',unitsMl:45},
{id:'granola',name:'Granola',priceCents:200,color:'#bc9256',unitsMl:30},
{id:'avelã',name:'Creme de avelã',priceCents:400,color:'#69402d',unitsMl:35},
{id:'banana',name:'Banana',priceCents:200,color:'#efce79',unitsMl:45},
{id:'condensado',name:'Leite condensado',priceCents:150,color:'#f8f1dc',unitsMl:30}];
export const brl=(cents:number)=>new Intl.NumberFormat('pt-BR',{style:'currency',currency:'BRL'}).format(cents/100);