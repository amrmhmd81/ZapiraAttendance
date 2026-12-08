importScripts('https://www.gstatic.com/firebasejs/10.14.1/firebase-app-compat.js');
importScripts('https://www.gstatic.com/firebasejs/10.14.1/firebase-messaging-compat.js');

firebase.initializeApp({
  apiKey: 'AIzaSyBjyKx_yDBByFk0yuwBow-lZQ170NMzexM',
  authDomain: 'zapira-attendance-81.firebaseapp.com',
  projectId: 'zapira-attendance-81',
  storageBucket: 'zapira-attendance-81.firebasestorage.app',
  messagingSenderId: '825126313213',
  appId: '1:825126313213:web:6b6c936223afd471f63294',
});

const messaging = firebase.messaging();

messaging.onBackgroundMessage((payload) => {
  const title = payload.notification?.title || 'ZapiraAttendance • حضور الزبيرة';
  const options = {
    body: payload.notification?.body || '',
    icon: '/icons/Icon-192.png',
    data: payload.data || {},
  };
  self.registration.showNotification(title, options);
});
