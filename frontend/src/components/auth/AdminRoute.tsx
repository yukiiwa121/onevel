import { Navigate, Outlet } from 'react-router'
import { useAuth } from '../../hooks/useAuth'

function AdminRoute() {
    const { isLoading, authError, refreshUser, isAuthenticated, isAdmin, hasLoggedOut,} = useAuth()
    //認証状態の確認中
    if (isLoading) {
        return (
            <div className="flex min-h-svh flex-col items-center justify-center bg-onevel-cream px-6"
                 role="status"
                 aria-live="polite">
                    <div className="mb-4 h-10 w-10 animate-spin rounded-full border-4
                                    border-green-200 border-t-green-700 motion-reduce:animate-none"
                         aria-hidden="true" />
                    <p className="font-medium text-green-800">
                        認証状態を確認中...
                    </p>
                    <p className="mt-2 text-sm text-gray-600">
                        しばらくお待ちください
                    </p>
                 </div>
        )
    }
    //認証状態の確認に失敗した場合
    if (authError) {
        return (
            <div className="flex min-h-svh items-center justify-center bg-onevel-cream px-6">
                <div className="w-full max-w-md rounded-xl bg-white p-8 text-center shadow-sm">
                    <h1 className="mb-4 text-xl font-bold text-green-800">
                        認証状態を確認できませんでした
                    </h1>

                    <p className="mb-2 text-sm text-red-600" role="alert">
                        {authError}
                    </p>
                    <p className="mb-6 text-sm text-gray-600">
                        通信環境をご確認のうえ、再試行してください
                    </p>

                    <button type="button"
                            onClick={() => void refreshUser()}
                            className="w-full rounded-lg bg-green-700 px-6 py-3 font-medium
                                       text-white transition-colors hover:bg-green-800
                                       focus-visible:outline-2 focus-visible:outline-offset-2
                                       focus-visible:outline-green-700">
                        再試行
                    </button>
                </div>
            </div>
        )
    }
    //未ログインの場合
    if (!isAuthenticated) {
        return ( <Navigate to={hasLoggedOut ? '/' : '/login' } replace /> )
    }
    //管理者権限がない場合
    if (!isAdmin) {
        return <Navigate to="/forbidden" replace />
    }
    //管理者専用ページを表示
    return <Outlet />
}

export default AdminRoute