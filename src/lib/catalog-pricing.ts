export type Choice={groupId:string;ingredientId:string;name:string;price_cents:number;portion_ml:number|null;color:string|null};
export type Group={id:string;name:string;min_choices:number;max_choices:number;free_choices:number};
export function evaluateSelection(base:number,capacity:number|null,groups:Group[],choices:Choice[]){
 const errors:string[]=[];let total=base,volume=0;const counts=new Map<string,number>();
 for(const c of choices){const g=groups.find(g=>g.id===c.groupId);if(!g){errors.push('Complemento inválido');continue}const count=(counts.get(g.id)??0)+1;counts.set(g.id,count);if(count>g.free_choices)total+=c.price_cents;volume+=c.portion_ml??0;}
 for(const g of groups){const n=counts.get(g.id)??0;if(n<g.min_choices)errors.push(g.name+': selecione pelo menos '+g.min_choices);if(n>g.max_choices)errors.push(g.name+': limite de '+g.max_choices);}
 if(capacity!==null&&volume>capacity)errors.push('Capacidade excedida');
 return {total,volume,errors};
}
