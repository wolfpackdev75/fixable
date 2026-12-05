// Run locally with Application Default Credentials for your Firebase project.
const {initializeApp}=require('firebase-admin/app');
const {getAuth}=require('firebase-admin/auth');
async function main(){
  const uid=process.argv[2], projectId=process.env.GOOGLE_CLOUD_PROJECT;
  if(!uid || !projectId)throw new Error('Set GOOGLE_CLOUD_PROJECT and supply the staff user UID.');
  initializeApp({projectId});
  const auth=getAuth(),user=await auth.getUser(uid);
  await auth.setCustomUserClaims(uid,{...user.customClaims,admin:true});
  console.log('Granted staff access to '+uid+'. Sign in again to refresh the claim.');
}
main().catch(error=>{console.error(error.message);process.exitCode=1;});
