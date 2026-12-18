package okhttp3.internal;

import okhttp3.Headers;
import okhttp3.RequestBody;
import okhttp3.ResponseBody;

/**
 * Compatibility shadow for the OkHttp 5.0.0-alpha.12 function file.
 *
 * <p>Aniyomi ext-lib 14 extensions were compiled against OkHttp alpha.12,
 * where Kotlin default arguments could inline calls to
 * {@code _UtilCommonKt.getCommonEmptyRequestBody()}. OkHttp 5.3.2 removed
 * those getters, so an extension that passes the default body to
 * {@code RequestsKt.POST$default} throws {@link NoSuchMethodError}.
 *
 * <p>This class is compiled to a separate {@code .dex} asset and is defined
 * by a private class loader only for Aniyomi extensions. It never replaces
 * the real OkHttp class in the app class loader, so OkHttp internals keep
 * using 5.3.2 while extension bytecode resolves the old getters here.
 */
@SuppressWarnings("unused")
public final class _UtilCommonKt {

    private _UtilCommonKt() {
    }

    public static RequestBody getCommonEmptyRequestBody() {
        return RequestBody.EMPTY;
    }

    public static Headers getCommonEmptyHeaders() {
        return new Headers.Builder().build();
    }

    public static ResponseBody getCommonEmptyResponse() {
        return ResponseBody.create(null, new byte[0]);
    }
}
