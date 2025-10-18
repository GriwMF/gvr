import http from 'k6/http';
import { check, sleep } from 'k6';

export const options = {
  vus: 10,
  duration: '30s',
};

export default function () {
  const query = `
    query {
      posts {
        id
        title
      }
    }
  `;

  const headers = {
    'Content-Type': 'application/json',
  };

  const res = http.post('http://localhost:3000/graphql', JSON.stringify({ query: query }), { headers: headers });
  check(res, { 'status was 200': (r) => r.status == 200 });
  sleep(1);
}
