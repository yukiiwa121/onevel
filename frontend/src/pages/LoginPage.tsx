import { useState } from 'react'
import type { FormEvent } from 'react'
import Header from '../components/common/Header'
import { useAuth } from '../hooks/useAuth'
import { Navigate, useNavigate, Link } from 'react-router'

function LoginPage() {
    const navigate = useNavigate()
    const { login, user, isLoading: isAuthLoading, isAuthenticated, authError, refreshUser, } = useAuth()
    const [email, setEmail] = useState<string>('')
    const [password,setPassword] = useState<string>('')
    const [errorMessage, setErrorMessage] = useState<string>('')
    const [isSubmitting,setIsSubmitting] = useState<boolean>(false)

    const isFormValid =
            email.trim() !== '' && password !== ''
    const isFormDisabled = isAuthLoading || isSubmitting || isAuthenticated || authError !== null
    
    // ログインフォーム送信処理
    const handleSubmit = async (e: FormEvent<HTMLFormElement>) => {
        e.preventDefault()

        if (!isFormValid || isFormDisabled) 
            { return }
        
        setErrorMessage('')
        setIsSubmitting(true)

        try {
            const data = await login({
                email: email.trim(),
                password: password,
            })

            setPassword('')

            if (data.user.role === 'admin') {
                navigate('/admin/dashboard', { replace: true })
            } else {
                navigate('/', { replace: true })
            }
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

    //認証状態の確認中
    if (isAuthLoading) {
        return (
            <div className="flex min-h-screen items-center justify-center bg-onevel-cream">
                <div role="status" className="flex flex-col items-center gap-4">
                    <div aria-hidden="true"
                         className="h-10 w-10 animate-spin rounded-full border-4 
                                    border-green-200 border-t-green-700" />

                        <p className="text-sm text-gray-600">
                            認証状態を確認中...
                        </p>
                </div>
            </div>
        )
    }

    // 認証状態の確認に失敗した場合
    if (authError) {
        return (
            <div className="flex min-h-screen items-center justify-center bg-onevel-cream px-4">
                <div className="w-full max-w-md rounded-2xl bg-white p-8 text-center shadow-md">

                    <h1 className="mb-4 text-xl font-bold text-gray-800">
                        認証状態を確認できませんでした
                    </h1>

                    <p role="alert" className="mb-6 text-sm text-red-600">
                        {authError}
                    </p>

                    <button type="button"
                            onClick={() => void refreshUser()}
                            className="w-full rounded-lg bg-green-700 px-4 py-3 font-semibold
                                       text-white hover:bg-green-800">
                        再試行
                    </button>
                </div>
            </div>
        )
    }

    // ログイン済みユーザーのアクセス制限
    if (isAuthenticated && user && !isSubmitting) {
        if (user.role === 'admin') {
            return <Navigate to="/admin/dashboard" replace />
        }
        return <Navigate to="/" replace />
    }

    return (
        <div className="flex min-h-screen flex-col bg-onevel-cream">

            {/* ヘッダー */}
            <Header />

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
                    <div className="mt-6 border-t border-gray-200 pt-6 text-center">
                        <p className="text-sm text-gray-600">
                            まだアカウントをお持ちでない方
                        </p>

                        <Link to="/register" 
                              className="mt-2 inline-block text-sm font-medium text-green-700 hover:underline">
                            新規会員登録はこちら
                        </Link>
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
