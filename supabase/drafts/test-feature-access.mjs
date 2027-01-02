export async function getTestFeatureAccess(client) {
 let premium=false;
 try {
  const {data,error}=await client.rpc("my_test_premium_status");
  premium=!error && data===true;
 } catch {}
 return Object.freeze({walking:true,basicScenery:true,basicMusic:true,premiumScenery:premium,premiumMusic:premium,soundMixer:premium,premiumRoutes:premium,adFree:premium});
}
// Test UI policy only. Production media authorization must be server-side.
