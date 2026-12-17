import { createApp } from './app.js';

const port = Number(process.env.PORT || 3000);
createApp().listen(port, () => {
  console.log(`mobile.antcv.org API listening on :${port}`);
});
