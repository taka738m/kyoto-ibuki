import test from 'node:test';
import assert from 'node:assert/strict';
import {hasPremium} from './entitlement.mjs';
const context={userId:'user-a',priceId:'price-test',liveMode:false,now:1000};
const record={userId:'user-a',priceId:'price-test',liveMode:false,verified:true,revoked:false,status:'active',paidThroughMs:2000};
const cases=[
['paid active',{},true],
['canceled but paid', {status:'canceled'},true],
['past due but paid',{status:'past_due'},true],
['expired',{paidThroughMs:1000},false],
['unverified',{verified:false},false],
['revoked',{revoked:true},false],
['other member',{userId:'user-b'},false],
['wrong price',{priceId:'other'},false],
['wrong environment',{liveMode:true},false],
['unpaid',{status:'unpaid'},false],
['missing expiration',{paidThroughMs:undefined},false],
['invalid expiration',{paidThroughMs:Infinity},false]
];
for(const [name,patch,expected] of cases) test(name,()=>assert.equal(hasPremium({...record,...patch},context),expected));
test('missing record',()=>assert.equal(hasPremium(null,context),false));
test('missing context',()=>assert.equal(hasPremium(record),false));
