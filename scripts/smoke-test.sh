#!/usr/bin/env sh
set -eu

CATALOG=${CATALOG_URL:-http://localhost:18081}
MEMBERS=${MEMBERS_URL:-http://localhost:18082}
LOANS=${LOANS_URL:-http://localhost:18083}
SUFFIX=$(date +%s)

echo "== Health checks =="
curl -fsS "$CATALOG/health"; echo
curl -fsS "$MEMBERS/health"; echo
curl -fsS "$LOANS/health"; echo

echo "== Create a unique book =="
BOOK=$(curl -fsS -X POST "$CATALOG/books" -H 'Content-Type: application/json' \
  -d "{\"title\":\"Smoke Test $SUFFIX\",\"author\":\"Automated Test\",\"genre\":\"Test\",\"year\":2026}")
echo "$BOOK"
BOOK_ID=$(printf '%s' "$BOOK" | sed -n 's/.*"id":[[:space:]]*\([0-9][0-9]*\).*/\1/p')

echo "== Create a unique member =="
MEMBER=$(curl -fsS -X POST "$MEMBERS/members" -H 'Content-Type: application/json' \
  -d "{\"name\":\"Smoke Test $SUFFIX\",\"email\":\"smoke-$SUFFIX@example.test\"}")
echo "$MEMBER"
MEMBER_ID=$(printf '%s' "$MEMBER" | sed -n 's/.*"id":[[:space:]]*\([0-9][0-9]*\).*/\1/p')

test -n "$BOOK_ID"
test -n "$MEMBER_ID"

echo "== Create loan (Loan Service calls Catalog and Member) =="
LOAN=$(curl -fsS -X POST "$LOANS/loans" -H 'Content-Type: application/json' \
  -d "{\"bookId\":$BOOK_ID,\"memberId\":$MEMBER_ID}")
echo "$LOAN"
LOAN_ID=$(printf '%s' "$LOAN" | sed -n 's/.*"id":[[:space:]]*\([0-9][0-9]*\).*/\1/p')
test -n "$LOAN_ID"

printf '%s' "$LOAN" | grep -q '"catalog-service"'
printf '%s' "$LOAN" | grep -q '"member-service"'

echo "== Return loan =="
RETURNED=$(curl -fsS -X POST "$LOANS/loans/$LOAN_ID/return")
echo "$RETURNED"
printf '%s' "$RETURNED" | grep -q '"status":"returned"'

echo "== All loans =="
curl -fsS "$LOANS/loans"; echo
echo "Smoke test passed."
