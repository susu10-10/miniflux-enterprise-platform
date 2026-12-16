import http from 'k6/http';
import { check, sleep } from 'k6';

export const options = {
  vus: 5,
  duration: '1m',
  thresholds: {
    http_req_failed: ['rate<0.01'],
    http_req_duration: ['p(95)<500'],
  },
};

const BASE_URL = __ENV.BASE_URL || 'http://localhost:8080';

export default function () {
  const health = http.get(`${BASE_URL}/healthcheck`);
  check(health, {
    'healthcheck status is 200': (r) => r.status === 200,
    'healthcheck body is OK': (r) => r.body.trim() === 'OK',
  });

  const login = http.get(`${BASE_URL}/`);
  check(login, {
    'login page status is 200': (r) => r.status === 200,
  });

  sleep(1);
}
