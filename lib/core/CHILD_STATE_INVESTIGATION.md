# Child profile state – investigation guide

## Expected flow

1. **Login**  
   - `AuthStorage.clearAllUserData()` (token, selectedChildId, cached_child cleared).  
   - `clearCurrentChild()`.  
   - `AuthStorage.setToken(newToken)`.  
   - Then `_refreshChildAfterLogin()` runs: `getChildren()` (GET /children/me with Bearer token).  
   - If the API returns a child: `setSelectedChildId`, `setCachedChild`, `setCurrentChild`.  
   - If the API returns empty: Home shows "Olá! Que bom te ver." (no child).

2. **Logout**  
   - `AuthStorage.clearAllUserData()` + `clearCurrentChild()`.  
   - So the next user never sees the previous user’s cache.

3. **Home**  
   - `_loadSelectedChild()`: calls `getChildren()` then fallback to `getCachedChild()` if list is empty.  
   - UI uses `currentChildNotifier` (ValueListenableBuilder).

---

## Where state can be lost

| Suspect | What to check |
|--------|----------------|
| **AuthStorage not cleared** | On logout/login you should see `[Auth] logout: clearing...` and `[Auth] login: clearing...` in the debug console. If not, logout/login path may not be called. |
| **getChildren() returns empty** | After login you should see `[Child] GET /children/me -> 200 bodyLen=... body={...}` and `[Login] _refreshChildAfterLogin: set child name=...`. If you see `-> 401` or `-> 404` or `bodyLen=0` or `returned empty`, the app never gets a child from the API. |
| **Token not sent** | If GET /children/me returns 401, the token may be missing or wrong. Check that login response contains a token and that `ApiClient` sends `Authorization: Bearer <token>` (see `_headers(withAuth: true)`). |
| **Backend** | In Postman: same token as the app would use, GET `{{baseUrl}}/children/me`. Must return 200 and JSON with `id`, `name`, `avatarUrl` (camelCase or PascalCase). Backend must use `User.FindFirst("ParentId")` and return the child for that parent. |
| **Parsing** | If status is 200 but you see `[Child] parse error: ...`, the JSON shape may not match. Log shows a short body preview; compare with your API response. |

---

## Debug logs (Debug build only)

Run the app in debug and watch the console:

- **Logout:** `[Auth] logout: clearing all user data + notifier`
- **Login:** `[Auth] login: clearing storage + notifier, then setting token`
- **GET child:** `[Child] GET /children/me -> <status> bodyLen=<n> body=<preview>`
- **Parsed child:** `[Child] parsed name=... id=... avatarUrl=true/false`
- **After login:** either `[Login] _refreshChildAfterLogin: set child name=...` or `getChildren() returned empty` or `_refreshChildAfterLogin error: ...`

---

## Checklist

1. Backend persists child per parent: child has `ParentUserId` and GET /children/me filters by `User.FindFirst("ParentId")`.
2. AuthStorage is cleared: logs show `[Auth] logout` and `[Auth] login` clearing.
3. getChildren() after login: logs show GET /children/me status and body; if 200 and body has id/name/avatarUrl, parsing should succeed.
4. API returns correct fields: backend returns at least `id`, `name`, and optionally `avatarUrl` (camelCase or PascalCase; app accepts both).
5. Token: login endpoint returns a JWT that includes the `ParentId` claim so GET /children/me can resolve the parent and return their child.

---

## If GET /children/me returns 401

- Token might not be set before the request: login does `await setToken(...)` then the screen calls `_refreshChildAfterLogin()`. There is a 250 ms delay before the first `getChildren()` to allow storage to persist.
- Or the auth backend might not be putting `ParentId` in the JWT. Verify the login response and the JWT payload (e.g. jwt.io) for a claim like `ParentId` or `parentId`.

## If GET /children/me returns 200 but list is empty

- Check the body preview in the log. If it’s `{}` or an unexpected shape, `_extractChildJson` may return null (e.g. wrapper like `{ "data": { ... } }` is supported; other wrappers may need to be added in `api_children_repository.dart`).
