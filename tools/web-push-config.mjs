import {readFile,writeFile} from 'node:fs/promises';
const config=JSON.parse(await readFile(process.argv[2]??'config/web.json','utf8'));
const options={apiKey:config.FIREBASE_API_KEY,appId:config.FIREBASE_APP_ID,projectId:config.FIREBASE_PROJECT_ID,
  authDomain:config.FIREBASE_AUTH_DOMAIN,storageBucket:config.FIREBASE_STORAGE_BUCKET,messagingSenderId:config.FIREBASE_SENDER_ID};
if(Object.values(options).some(value=>!value))throw new Error('Missing Firebase web configuration field.');
await writeFile('web/firebase-worker-config.js','self.greenfixFirebase = '+JSON.stringify(options)+';\n');
