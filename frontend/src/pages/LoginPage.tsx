import { useState } from 'react'
import type { FormEvent } from 'react'
import { Link } from 'react-router'
import { useAuth } from '../hooks/useAuth'

function LoginPage() {
    const { login, isLoading: isAuthLoading, isAuthenticated, } = useAuth()
    const [email, setEmail] = useState<string>('')
    const [password,setPassword] = useState<string>('')
    const [successMessage, setSuccessMessage] = useState<string>('')
    const [errorMessage, setErrorMessage] = useState<string>('')
    const [isSubmitting,setIsSubmitting] = useState<boolean>(false)

    const isFormValid =
            email.trim() !== '' && password !== ''
    const isFormDisabled = isAuthLoading || isSubmitting || isAuthenticated
    
    // ログインフォーム送信処理
    const handleSubmit = async (e: FormEvent<HTMLFormElement>) => {
        e.preventDefault()

        if (!isFormValid || isFormDisabled) return
        
        setSuccessMessage('')
        setErrorMessage('')
        setIsSubmitting(true)

        try {
            const data = await login({
                email: email.trim(),
                password: password,
            })
            setSuccessMessage(data.message)
            setPassword('')
        } catch (error) {
            if (error instanceof Error) {
                setErrorMessage(error.message)
            } else {
                setErrorMessage('ログインに失敗しました')
            }
            
        } finally {
            setIsSubmitting(false)
        }
    }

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

                    {/* ログイン成功メッセージ */}
                    {successMessage && (
                        <div role="status" className="mb-6 rounded-lg border border-green-200 bg-green-50 p-4 text-sm text-green-700">
                            {successMessage}
                        </div>
                    )}

                    {/* ログインエラーメッセージ */}
                    {errorMessage && (
                        <div role="alert"
                             className="mb-6 rounded-lg border border-red-200 bg-red-50 p-4 text-sm text-red-700">
                                {errorMessage}
                        </div>
                    )}

                    {/* ログインフォーム */}
                    <form onSubmit={handleSubmit} className="space-y-6">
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
                            value={email}
                            onChange={(e) => setEmail(e.target.value)}
                            required
                            disabled={isFormDisabled}
                            className="w-full rounded-lg border border-gray-300 px-4 py-3 outline-none 
                                      focus:border-green-600 focus:ring-2 focus:ring-green-200
                                      disabled:bg-gray-100 disabled:cursor-not-allowed" />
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
                            value={password}
                            onChange={(e) => setPassword(e.target.value)}
                            required
                            disabled={isFormDisabled}
                            className="w-full rounded-lg border border-gray-300 px-4 py-3 outline-none 
                                       focus:border-green-600 focus:ring-2 focus:ring-green-200
                                       disabled:bg-gray-100 disabled:cursor-not-allowed"/>
                     </div>

                     {/* ログインボタン */}
                     <button type="submit"  disabled={!isFormValid || isFormDisabled}
                             className="w-full rounded-lg bg-green-700 px-4 py-3 font-semibold text-white 
                             transition-colors hover:bg-green-800
                             disabled:cursor-not-allowed disabled:bg-gray-300">
                         {isAuthLoading ? '認証状態を確認中...': isSubmitting ? 'ログイン中...' : isAuthenticated ? 'ログイン済み' : 'ログイン'}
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
