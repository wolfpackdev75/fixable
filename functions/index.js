const { onDocumentUpdated } = require('firebase-functions/v2/firestore');
const { initializeApp } = require('firebase-admin/app');
const { getFirestore } = require('firebase-admin/firestore');
const { getMessaging } = require('firebase-admin/messaging');
initializeApp();

exports.notifyRepair = onDocumentUpdated({document:'reports/{reportId}',retry:true},async event => {
  const before=event.data.before.data(), after=event.data.after.data();
  if(before.progress===after.progress && before.status===after.status) return;
  const devices=await getFirestore().collection('users').doc(after.reporterId).collection('devices').get();
  const id=event.params.reportId;
  for(let start=0;start<devices.docs.length;start+=500){
    const batch=devices.docs.slice(start,start+500);
    const result=await getMessaging().sendEachForMulticast({
      tokens:batch.map(doc=>doc.get('token')),
      notification:{title:'GreenFix repair update',body:after.status+' · '+after.progress+'%'},
      data:{reportId:id},android:{notification:{tag:id}},
      webpush:{notification:{tag:id},fcmOptions:{link:'https://'+process.env.GCLOUD_PROJECT+'.web.app/#/reports/'+id}}
    });
    const invalid=['messaging/registration-token-not-registered','messaging/invalid-registration-token'];
    await Promise.all(result.responses.map((r,i)=>invalid.includes(r.error?.code)?batch[i].ref.delete():Promise.resolve()));
    if(result.responses.some(r=>r.error && !invalid.includes(r.error.code)))throw new Error('Device delivery requires a retry.');
  }
});
