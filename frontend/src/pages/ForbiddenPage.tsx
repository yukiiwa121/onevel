import { Link } from 'react-router'
import Header from '../components/common/Header'

function ForbiddenPage() {
    return (
        <div className="flex min-h-svh flex-col bg-onevel-cream">
            <Header />

            <main className="flex flex-1 items-center justify-center px-6 py-12">
                <div className="w-full max-w-md rounded-xl bg-white p-8 text-center shadow-sm">
                    {/* アクセス拒否アイコン */}
                     <div className="mx-auto mb-4 flex h-16 w-16 items-center justify-center rounded-full bg-green-50">
                         <svg
                            xmlns="http://www.w3.org/2000/svg"
                            viewBox="0 0 24 24"
                            fill="none"
                            stroke="currentColor"
                            strokeLinecap="round"
                            strokeLinejoin="round"
                            className="h-9 w-9 text-green-700"
                            aria-hidden="true">
                                <path d="M12 22s8-4 8-11V5l-8-3-8 3v6c0 7 8 11 8 11" />
                                <path d="M12 8v4" />
                                <path d="M12 16h.01" />
                            </svg>
                     </div>
                    
                    {/* エラー番号 */}
                    <p className="mb-3 text-4xl font-bold text-green-700">
                        403
                    </p>

                    {/* エラーメッセージ */}
                    <h1 className="mb-4 text-xl font-bold text-green-800">
                        アクセス権限がありません
                    </h1>
                    <p className="mb-8 text-sm leading-relaxed text-gray-600">
                        このページは管理者のみアクセスできます
                    </p>

                    {/* トップページへのリンク */}
                    <Link to="/" className="block w-full rounded-lg bg-green-700 px-6 py-3 font-medium
                                            text-white transition-colors hover:bg-green-800 
                                            focus-visible:outline-2 focus-visible:outline-offset-2
                                            focus-visible:outline-green-700">
                        トップページへ戻る
                     </Link>
                </div>
            </main>
        </div>
    )
}

export default ForbiddenPage