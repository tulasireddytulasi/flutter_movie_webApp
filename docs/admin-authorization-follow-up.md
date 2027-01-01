# Admin Labels: Current Plan and Future Authorization

## Current simple plan

Use the Appwrite Auth user label `admin` to distinguish administrators from regular users.

- Assign the label manually through Appwrite Console → Auth → Users → select the user → Labels.
- An authenticated user with the `admin` label sees the relevant management features in the app.
- Users without that label and signed-out visitors do not receive admin UI access.
- New users must not receive the `admin` label by default.
- This is an application role, not Appwrite Console membership.

For now, the intended scope is conditional UI only. Backend authorization is a future task. This document does not implement labels, UI checks, or permissions.

## Important limitation: UI controls can be bypassed

Hiding or disabling a button changes what the app displays; it does not change what the backend allows. A user may send a request directly without using the app's buttons. Client-side role checks are not a security boundary.

Until backend enforcement is implemented, privileged operations are not protected by this UI plan. Existing backend permissions still determine actual access. Do not treat hidden upload, edit, or delete controls as authorization.

## Future implementation: backend authorization

### 1. Review privileged operations

Inventory the resources and endpoints used for uploading, editing, deleting, and any other management actions. Review their existing permissions before making changes.

### 2. Enforce Appwrite permissions

- Grant the necessary management permissions to `Role.label('admin')` on the relevant Appwrite resources.
- Keep public or ordinary signed-in read access where intended.
- Review both table-level and row-level permissions: another broad permission must not unintentionally grant the same management access to regular users.
- Do not grant privileged writes to all signed-in users or to the public.
- Ensure only trusted administrative tooling or server code can assign or remove the `admin` label.

### 3. Enforce server-side checks

For custom endpoints, Appwrite Functions, and the R2 upload-signing Worker:

- Verify the caller's Appwrite authentication using a supported server-side verification flow.
- Obtain the user's current labels from a trusted Appwrite source. Do not trust a label, role, or user ID supplied by the client alone.
- Require the `admin` label before issuing upload URLs or performing privileged actions.
- Reject unauthenticated requests and authenticated non-admin requests appropriately.
- Keep server API keys and R2 credentials out of the Flutter client.
- Remember that server API keys can bypass normal resource permissions; server handlers using them must perform their own authorization checks.
- Keep upload authorization scoped to the permitted object paths, file types, size limits, and a short expiration.

### 4. Verify independently of the UI

Test the protected backend operations directly, not only through buttons:

| Caller | Expected result for a privileged operation |
|---|---|
| Signed out | Rejected |
| Authenticated regular user | Rejected |
| Authenticated admin | Allowed within the operation's scope |
| Former admin after label removal | Rejected once the authorization change is effective |

Also verify that normal browsing still works for its intended audience and that client-supplied role claims do not grant access.

## Completion criteria for the future task

The UI reflects the user's role, and every privileged backend operation independently checks authorization. Removing the `admin` label removes management access, rather than only hiding the controls.
