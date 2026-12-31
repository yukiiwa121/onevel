import { Navigate, Outlet } from 'react-router'
import { useAuth } from '../../hooks/useAuth'

function MemberRoute() {
    const {
        user,
        isLoading,
        authError,
        refreshUser,
        isAuthenticated,
        hasLoggedOut,
    } = useAuth()

    // 認証確認中
    if (isLoading) {
        return (
            <div
                className="flex min-h-svh items-center
                           justify-center bg-onevel-cream"
            >
                <div
                    role="status"
                    aria-live="polite"
                    className="flex flex-col
                               items-center gap-4"
                >
                    <div
                        aria-hidden="true"
                        className="h-10 w-10 animate-spin
                                   rounded-full border-4
                                   border-green-200
                                   border-t-green-600"
                    />

                    <p className="text-sm text-gray-600">
                        認証情報を確認しています...
                    </p>
                </div>
            </div>
        )
    }

    // 認証情報の取得失敗
    if (authError) {
        return (
            <div
                className="flex min-h-svh items-center
                           justify-center bg-onevel-cream px-4"
            >
                <div
                    className="w-full max-w-md rounded-2xl
                               border border-gray-200
                               bg-white p-8 text-center
                               shadow-sm"
                >
                    <h1
                        className="text-lg font-bold
                                   text-gray-800"
                    >
                        認証情報を取得できませんでした
                    </h1>

                    <p
                        role="alert"
                        className="mt-4 text-sm text-red-600"
                    >
                        {authError}
                    </p>

                    <button
                        type="button"
                        onClick={() => {
                            void refreshUser()
                        }}
                        className="mt-6 rounded-lg
                                   bg-green-600 px-6 py-3
                                   text-sm font-semibold
                                   text-white
                                   hover:bg-green-700"
                    >
                        再試行する
                    </button>
                </div>
            </div>
        )
    }

    // 未ログイン
    if (!isAuthenticated) {
        return (
            <Navigate
                to={hasLoggedOut ? '/' : '/login'}
                replace
            />
        )
    }

    // 一般会員以外はアクセス不可
    if (user?.role !== 'member') {
        return (
            <Navigate
                to="/forbidden"
                replace
            />
        )
    }

    // 一般会員のみアクセス可能
    return <Outlet />
}

export default MemberRoute
