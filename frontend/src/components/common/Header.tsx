import { Link } from 'react-router'
import { useAuth } from '../../hooks/useAuth'

function Header() {
    const { user, isAuthenticated, isAdmin, isLoading, authError, } = useAuth()

    return (
        <header className="relative z-40 bg-white px-5 py-3 shadow-sm">
            <div className="flex items-center justify-between gap-3">

                {/* OneVelのロゴ */}
                <Link to="/" className="shrink-0 text-2xl font-bold text-green-800">
                    OneVel
                </Link>

                {/* ヘッダー右側 */}
                <div className="flex min-w-0 items-center gap-3">

                    {/* 認証情報 */}
                    {isLoading ? (
                        <span>認証状態を確認中...</span>
                    ) : authError ? (
                        <span>認証確認エラー</span>
                    ) : isAuthenticated ? (
                        <span>
                            {isAdmin && '管理者' }
                            {user?.name}
                        </span>
                    ) : (
                        <span>未ログイン</span>
                    )}

                 {/* メニューボタン */}
                 <button 
                     type="button"
                     aria-label="メニューを開く"
                     className="flex shrink-0 flex-col items-center gap-1 rounded-lg px-3 py-2 text-green-800
                               transition-colors hover:bg-green-50 focus-visible:outline-2
                               focus-visible:outline-green-700">
                       <svg
                         xmlns="http://www.w3.org/2000/svg"
                         className="h-7 w-7"
                         fill="none"
                         viewBox="0 0 24 24"
                         stroke="currentColor"
                         strokeWidth={2}
                         strokeLinecap="round"
                         aria-hidden="true">
                            <path d="M4 6h16M4 12h16M4 18h16" />
                        </svg>

                        <span className="text-xs font-medium">
                            メニュー
                        </span>
                 </button>
                </div>

            </div>
        </header>
    )
}

export default Header