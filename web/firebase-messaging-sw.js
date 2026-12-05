/* The Firebase web app configuration is generated before a connected web build. */
importScripts('firebase-worker-config.js');
importScripts('https://www.gstatic.com/firebasejs/12.4.0/firebase-app-compat.js');
importScripts('https://www.gstatic.com/firebasejs/12.4.0/firebase-messaging-compat.js');
firebase.initializeApp(self.greenfixFirebase);
firebase.messaging();
