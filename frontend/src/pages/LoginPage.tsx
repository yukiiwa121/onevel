import { Link } from 'react-router'

function LoginPage() {
    return (
        <div className="flex min-h-screen flex-col bg-green-50">

            {/* ヘッダー */}
            <header className="border-b border-green-100 bg-white px-6 py-4">
              <div className="mx-auto flex max-w-7xl items-center justify-between">
                  <Link to="/" className="text-2xl font-bold text-green-800">
                      OneVel
                  </Link>

                  <Link to="/" className="text-sm text-green-700 hover:underline">
                     トップページへ
                  </Link>
              </div>
            </header>

            {/* メイン */}
            <main className="flex flex-1 items-center justify-center px-4 py-12">
                <div className="w-full max-w-md rounded-2xl bg-white p-8 shadow-md">

                    {/* タイトル */}
                    <div className="mb-8 text-center">
                        <h1 className="text-3xl font-bold text-green-800">
                            ログイン
                        </h1>

                        <p className="mt-2 text-sm text-gray-500">
                            OneVelへようこそ
                        </p>
                    </div>

                    {/* ログインフォーム */}
                    <form className="space-y-6">
                     <div>
                        <label htmlFor="email" className="mb-2 block text-sm font-medium text-gray-700">
                            メールアドレス
                        </label>

                        <input 
                            id="email"
                            name="email"
                            type="email"
                            autoComplete="email"
                            placeholder="example@example.com"
                            required
                            className="w-full rounded-lg border border-gray-300 px-4 py-3 outline-none 
                                      focus:border-green-600 focus:ring-2 focus:ring-green-200" />
                     </div>

                     {/* パスワード */}
                     <div>
                         <label htmlFor="password" className="mb-2 block text-sm font-medium text-gray-700">
                             パスワード
                         </label>

                         <input
                            id="password"
                            name="password"
                            type="password"
                            autoComplete="current-password"
                            placeholder="パスワードを入力"
                            required
                            className="w-full rounded-lg border border-gray-300 px-4 py-3 outline-none 
                                       focus:border-green-600 focus:ring-2 focus:ring-green-200"/>
                     </div>

                     {/* ログインボタン */}
                     <button type="button" className="w-full rounded-lg bg-green-700 px-4 py-3 font-semibold text-white transition-colors hover:bg-green-800">
                         ログイン
                     </button>
                    </form>

                    {/* 新規会員登録案内 */}
                    <div className="mt-8 border-t border-gray-200 pt-6 text-center">
                        <p className="text-sm text-gray-600">
                            アカウントをお持ちでない方
                        </p>

                        <p className="mt-2 text-sm text-gray-400">
                            新規会員登録
                        </p>
                    </div>
                </div>
            </main>

            {/* フッター */}
            <footer className="py-4 text-center text-xs text-gray-500">
                © OneVel
            </footer>
        </div>
    )
}

export default LoginPage
