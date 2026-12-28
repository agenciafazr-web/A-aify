export type Choice={visualType?:'syrup'|'layer';groupId:string;ingredientId:string;name:string;price_cents:number;portion_ml:number|null;color:string|null};
export type Group={id:string;name:string;min_choices:number;max_choices:number;free_choices:number;auto_fill?:boolean;minimum_base_ml?:number};
export function evaluateSelection(base:number,capacity:number|null,groups:Group[],choices:Choice[]){
 const errors:string[]=[];let total=base,volume=0;const counts=new Map<string,number>();
 for(const c of choices){const g=groups.find(g=>g.id===c.groupId);if(!g){errors.push('Complemento inválido');continue}const count=(counts.get(g.id)??0)+1;counts.set(g.id,count);if(count>g.free_choices)total+=c.price_cents;if(!g.auto_fill)volume+=c.portion_ml??0;}
 for(const g of groups){const n=counts.get(g.id)??0;if(n<g.min_choices)errors.push(g.name+': selecione pelo menos '+g.min_choices);if(n>g.max_choices)errors.push(g.name+': limite de '+g.max_choices);}
 const minimum=groups.filter(g=>g.auto_fill).reduce((n,g)=>n+(g.minimum_base_ml??0),0);
 if(capacity!==null&&volume+minimum>capacity)errors.push('Capacidade excedida');
 return {total,volume,errors};
}

export function visualLayers(choices:Choice[],groups:Group[],capacity:number|null):Choice[]{
 if(capacity===null)return choices;
 const base=choices.filter(c=>groups.some(g=>g.id===c.groupId&&g.auto_fill));
 if(!base.length)return choices;
 const fixed=choices.filter(c=>!base.includes(c)).reduce((n,c)=>n+(c.portion_ml??0),0);
 const remaining=Math.max(0,capacity-fixed);let index=0;
 return choices.map(c=>base.includes(c)?{...c,portion_ml:Math.floor(remaining/base.length)+(index++<remaining%base.length?1:0)}:c);
}
