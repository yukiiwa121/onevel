import { useRef, useState } from 'react'
import type { FormEvent } from 'react'
import { Link, Navigate, useNavigate } from 'react-router'
import Header from '../components/common/Header'
import { useAuth } from '../hooks/useAuth'
import { RegisterApiError } from '../api/auth'
import type { RegisterCredentials } from '../types/auth'

type RegisterFormErrors = Partial<
    Record<keyof RegisterCredentials, string>
>

function RegisterPage() {
    const navigate = useNavigate()

    const {
        register,
        user,
        isLoading,
        isAuthenticated,
        authError,
        refreshUser,
    } = useAuth()

    const [form, setForm] = useState<RegisterCredentials>({
        name: '',
        email: '',
        password: '',
        password_confirmation: '',
    })

    const [fieldErrors, setFieldErrors] =
        useState<RegisterFormErrors>({})

    const [errorMessage, setErrorMessage] = useState('')
    const [isSubmitting, setIsSubmitting] = useState(false)

    const submittingRef = useRef(false)

    // 入力値の更新
    const handleChange = (
        field: keyof RegisterCredentials,
        value: string
    ) => {
        setForm((prev) => ({
            ...prev,
            [field]: value,
        }))

        setFieldErrors((prev) => ({
            ...prev,
            [field]: undefined,
        }))

        setErrorMessage('')
    }

    // フロントエンドの入力チェック
    const validateForm = (): RegisterFormErrors => {
        const errors: RegisterFormErrors = {}

        if (!form.name.trim()) {
            errors.name = 'お名前を入力してください'
        } else if (Array.from(form.name.trim()).length > 50) {
            errors.name = 'お名前は50文字以内で入力してください'
        }

        if (!form.email.trim()) {
            errors.email = 'メールアドレスを入力してください'
        } else if (form.email.trim().length > 255) {
            errors.email =
                'メールアドレスは255文字以内で入力してください'
        }

        if (!form.password.trim()) {
            errors.password = 'パスワードを入力してください'
        } else if (Array.from(form.password).length < 10) {
            errors.password =
                'パスワードは10文字以上で入力してください'
        } else if (
            new TextEncoder().encode(form.password).length > 72
        ) {
            errors.password =
                'パスワードは72バイト以内で入力してください'
        }

        if (!form.password_confirmation.trim()) {
            errors.password_confirmation =
                '確認用パスワードを入力してください'
        } else if (
            form.password !== form.password_confirmation
        ) {
            errors.password_confirmation =
                'パスワードが一致していません'
        }

        return errors
    }

    // 会員登録処理
    const handleSubmit = async (
        event: FormEvent<HTMLFormElement>
    ) => {
        event.preventDefault()

        if (
            submittingRef.current ||
            isLoading ||
            isAuthenticated ||
            authError
        ) {
            return
        }

        setErrorMessage('')

        const errors = validateForm()

        setFieldErrors(errors)

        if (Object.keys(errors).length > 0) {
            return
        }

        submittingRef.current = true
        setIsSubmitting(true)

        try {
            await register({
                name: form.name.trim(),
                email: form.email.trim(),
                password: form.password,
                password_confirmation: form.password_confirmation,
            })

            setForm({
                name: '',
                email: '',
                password: '',
                password_confirmation: '',
            })

            navigate('/', { replace: true })
        } catch (error) {
            if (error instanceof RegisterApiError) {
                const errors: RegisterFormErrors = {}

                for (const fieldError of error.errors) {
                    switch (fieldError.field) {
                        case 'name':
                        case 'email':
                        case 'password':
                        case 'password_confirmation':
                            errors[fieldError.field] =
                                fieldError.message
                            break
                    }
                }

                setFieldErrors(errors)
                setErrorMessage(error.message)
            } else {
                setErrorMessage(
                    error instanceof Error
                        ? error.message
                        : '会員登録に失敗しました'
                )
            }
        } finally {
            submittingRef.current = false
            setIsSubmitting(false)
        }
    }

    // 認証状態の確認中
    if (isLoading) {
        return (
            <div className="min-h-screen bg-onevel-cream">
                <Header />
                <main className="pt-32 text-center">
                    <p>読み込み中...</p>
                </main>
            </div>
        )
    }

    // 認証状態の取得失敗
    if (authError) {
        return (
            <div className="min-h-screen bg-onevel-cream">
                <Header />
                <main className="pt-32 text-center">
                    <p className="mb-4 text-red-600">
                        {authError}
                    </p>

                    <button
                        type="button"
                        onClick={() => void refreshUser()}
                        className="rounded-lg bg-green-700 px-6 py-3 text-white"
                    >
                        再試行
                    </button>
                </main>
            </div>
        )
    }

    // ログイン済みの場合
    if (isAuthenticated) {
        return (
            <Navigate
                to={
                    user?.role === 'admin'
                        ? '/admin/dashboard'
                        : '/'
                }
                replace
            />
        )
    }

    return (
        <div className="min-h-screen bg-onevel-cream">
            <Header />

            <main className="px-4 pb-16 pt-28">
                <div className="mx-auto max-w-md rounded-2xl bg-white p-6 shadow-sm sm:p-8">
                    <h1 className="text-center text-2xl font-bold text-green-800">
                        新規会員登録
                    </h1>

                    <p className="mt-3 text-center text-sm text-gray-600">
                        愛犬との旅をもっと楽しもう
                    </p>

                    <form
                        onSubmit={handleSubmit}
                        className="mt-8 space-y-5"
                    >
                        {errorMessage && (
                            <p
                                role="alert"
                                className="rounded-lg bg-red-50 p-3 text-sm text-red-600"
                            >
                                {errorMessage}
                            </p>
                        )}

                        {/* 名前 */}
                        <div>
                            <label
                                htmlFor="name"
                                className="mb-2 block text-sm font-medium text-gray-700"
                            >
                                お名前
                                <span className="ml-2 text-xs text-red-600">
                                    必須
                                </span>
                            </label>

                            <input
                                id="name"
                                name="name"
                                type="text"
                                autoComplete="name"
                                required
                                maxLength={50}
                                value={form.name}
                                onChange={(event) =>
                                    handleChange(
                                        'name',
                                        event.target.value
                                    )
                                }
                                disabled={isSubmitting}
                                aria-invalid={Boolean(fieldErrors.name)}
                                aria-describedby={
                                    fieldErrors.name
                                        ? 'name-error'
                                        : undefined
                                }
                                placeholder="山田 太郎"
                                className="w-full rounded-lg border border-gray-300 px-4 py-3 focus:border-green-600 focus:outline-none focus:ring-1 focus:ring-green-600"
                            />

                            {fieldErrors.name && (
                                <p
                                    id="name-error"
                                    className="mt-1 text-sm text-red-600"
                                >
                                    {fieldErrors.name}
                                </p>
                            )}
                        </div>

                        {/* メールアドレス */}
                        <div>
                            <label
                                htmlFor="email"
                                className="mb-2 block text-sm font-medium text-gray-700"
                            >
                                メールアドレス
                                <span className="ml-2 text-xs text-red-600">
                                    必須
                                </span>
                            </label>

                            <input
                                id="email"
                                name="email"
                                type="email"
                                autoComplete="email"
                                required
                                maxLength={255}
                                value={form.email}
                                onChange={(event) =>
                                    handleChange(
                                        'email',
                                        event.target.value
                                    )
                                }
                                disabled={isSubmitting}
                                aria-invalid={Boolean(fieldErrors.email)}
                                aria-describedby={
                                    fieldErrors.email
                                        ? 'email-error'
                                        : undefined
                                }
                                placeholder="example@email.com"
                                className="w-full rounded-lg border border-gray-300 px-4 py-3 focus:border-green-600 focus:outline-none focus:ring-1 focus:ring-green-600"
                            />

                            {fieldErrors.email && (
                                <p
                                    id="email-error"
                                    className="mt-1 text-sm text-red-600"
                                >
                                    {fieldErrors.email}
                                </p>
                            )}
                        </div>

                        {/* パスワード */}
                        <div>
                            <label
                                htmlFor="password"
                                className="mb-2 block text-sm font-medium text-gray-700"
                            >
                                パスワード
                                <span className="ml-2 text-xs text-red-600">
                                    必須
                                </span>
                            </label>

                            <input
                                id="password"
                                name="password"
                                type="password"
                                autoComplete="new-password"
                                required
                                minLength={10}
                                value={form.password}
                                onChange={(event) =>
                                    handleChange(
                                        'password',
                                        event.target.value
                                    )
                                }
                                disabled={isSubmitting}
                                aria-invalid={Boolean(fieldErrors.password)}
                                aria-describedby={
                                    fieldErrors.password
                                        ? 'password-help password-error'
                                        : 'password-help'
                                }
                                placeholder="10文字以上のパスワード"
                                className="w-full rounded-lg border border-gray-300 px-4 py-3 focus:border-green-600 focus:outline-none focus:ring-1 focus:ring-green-600"
                            />

                            <p
                                id="password-help"
                                className="mt-1 text-xs text-gray-500"
                            >
                                10文字以上
                            </p>

                            {fieldErrors.password && (
                                <p
                                    id="password-error"
                                    className="mt-1 text-sm text-red-600"
                                >
                                    {fieldErrors.password}
                                </p>
                            )}
                        </div>

                        {/* パスワード確認 */}
                        <div>
                            <label
                                htmlFor="password_confirmation"
                                className="mb-2 block text-sm font-medium text-gray-700"
                            >
                                パスワード（確認）
                                <span className="ml-2 text-xs text-red-600">
                                    必須
                                </span>
                            </label>

                            <input
                                id="password_confirmation"
                                name="password_confirmation"
                                type="password"
                                autoComplete="new-password"
                                required
                                value={form.password_confirmation}
                                onChange={(event) =>
                                    handleChange(
                                        'password_confirmation',
                                        event.target.value
                                    )
                                }
                                disabled={isSubmitting}
                                aria-invalid={Boolean(
                                    fieldErrors.password_confirmation
                                )}
                                aria-describedby={
                                    fieldErrors.password_confirmation
                                        ? 'password-confirmation-error'
                                        : undefined
                                }
                                placeholder="パスワードを再入力"
                                className="w-full rounded-lg border border-gray-300 px-4 py-3 focus:border-green-600 focus:outline-none focus:ring-1 focus:ring-green-600"
                            />

                            {fieldErrors.password_confirmation && (
                                <p
                                    id="password-confirmation-error"
                                    className="mt-1 text-sm text-red-600"
                                >
                                    {fieldErrors.password_confirmation}
                                </p>
                            )}
                        </div>

                        <button
                            type="submit"
                            disabled={isSubmitting}
                            className="w-full rounded-lg bg-green-700 py-3 font-medium text-white transition-colors hover:bg-green-800 disabled:cursor-not-allowed disabled:opacity-50"
                        >
                            {isSubmitting
                                ? '登録中...'
                                : '無料で会員登録する'}
                        </button>
                    </form>

                    <div className="mt-6 border-t border-gray-200 pt-6 text-center">
                        <p className="text-sm text-gray-600">
                            すでにアカウントをお持ちの方
                        </p>

                        <Link
                            to="/login"
                            className="mt-2 inline-block text-sm font-medium text-green-700 hover:underline"
                        >
                            ログインはこちら
                        </Link>
                    </div>
                </div>
            </main>
        </div>
    )
}

export default RegisterPage