import assert from 'node:assert/strict';
import test from 'node:test';

import { createApp } from '../src/index.js';

test('Auth (Register/Login/Me) + Jars & Transactions CRUD + Online Notifications API', async () => {
  const { app, db } = createApp({ dbPath: ':memory:', jwtSecret: 'test-secret' });
  const server = app.listen(0);
  const { port } = server.address();
  const baseUrl = `http://127.0.0.1:${port}`;

  try {
    // 1. Register new member
    const regRes = await fetch(`${baseUrl}/api/auth/register`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({
        username: 'piggyfan',
        email: 'piggy@example.com',
        password: 'password123',
        displayName: 'น้องหมูออมเก่ง',
      }),
    });
    assert.equal(regRes.status, 201);
    const regJson = await regRes.json();
    assert.ok(regJson.token);
    assert.equal(regJson.user.username, 'piggyfan');

    // 2. Login with email & password
    const loginRes = await fetch(`${baseUrl}/api/auth/login`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({
        identifier: 'piggy@example.com',
        password: 'password123',
      }),
    });
    assert.equal(loginRes.status, 200);
    const { token } = await loginRes.json();
    assert.ok(token);

    const authHeaders = {
      'Content-Type': 'application/json',
      Authorization: `Bearer ${token}`,
    };

    // 3. Read starter jar + Create new jar
    const list1 = await (await fetch(`${baseUrl}/api/jars`, { headers: authHeaders })).json();
    assert.equal(list1.jars.length, 1);

    const createRes = await fetch(`${baseUrl}/api/jars`, {
      method: 'POST',
      headers: authHeaders,
      body: JSON.stringify({
        id: 'jar_trip',
        name: 'ทริปญี่ปุ่น',
        goalAmount: 25000,
        category: 'ท่องเที่ยว',
        skinId: 'skin_mint',
      }),
    });
    assert.equal(createRes.status, 201);

    // 4. Update jar
    const updateRes = await fetch(`${baseUrl}/api/jars/jar_trip`, {
      method: 'PUT',
      headers: authHeaders,
      body: JSON.stringify({
        goalAmount: 30000,
        headwearId: 'head_wizard_hat',
        eyewearId: 'eye_cyber_visor',
      }),
    });
    assert.equal(updateRes.status, 200);
    const updatedJson = await updateRes.json();
    assert.equal(updatedJson.jar.goalAmount, 30000);
    assert.equal(updatedJson.jar.headwearId, 'head_wizard_hat');

    // 5. Create deposit & withdrawal transactions
    const depRes = await fetch(`${baseUrl}/api/jars/jar_trip/transactions`, {
      method: 'POST',
      headers: authHeaders,
      body: JSON.stringify({
        id: 'tx_1',
        type: 'deposit',
        amount: 1000,
        moneyKind: 'banknote',
        moneyLabel: '฿1,000',
      }),
    });
    assert.equal(depRes.status, 201);

    const wdRes = await fetch(`${baseUrl}/api/jars/jar_trip/transactions`, {
      method: 'POST',
      headers: authHeaders,
      body: JSON.stringify({
        id: 'tx_2',
        type: 'withdrawal',
        amount: 200,
        moneyKind: 'banknote',
        moneyLabel: '฿200',
        reasonTag: 'ค่าอาหาร',
        note: 'ราเมน',
      }),
    });
    assert.equal(wdRes.status, 201);

    // 6. Delete jar & verify carryOver preserves deposit progress (1000)
    const delRes = await fetch(`${baseUrl}/api/jars/jar_trip`, {
      method: 'DELETE',
      headers: authHeaders,
    });
    assert.equal(delRes.status, 200);
    const delJson = await delRes.json();
    assert.equal(delJson.addedCarryOver, 1000);

    const listAfter = await (await fetch(`${baseUrl}/api/jars`, { headers: authHeaders })).json();
    assert.equal(listAfter.deletedCarryOver, 1000);

    // 7. Send & list Online Notifications
    const sendNotiRes = await fetch(`${baseUrl}/api/notifications/send`, {
      method: 'POST',
      headers: authHeaders,
      body: JSON.stringify({
        title: 'ได้เวลาหยอดกระปุกแล้ว!',
        body: 'ออมวันละนิด พิชิตเป้าหมายไวๆ นะ 🐷',
      }),
    });
    assert.equal(sendNotiRes.status, 201);

    const notiList = await (
      await fetch(`${baseUrl}/api/notifications`, { headers: authHeaders })
    ).json();
    assert.ok(notiList.notifications.length >= 2);
  } finally {
    server.close();
    db.close();
  }
});
