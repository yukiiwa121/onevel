import { Link } from 'react-router'
import { useEffect, useState } from 'react'
import Header from '../../components/common/Header'
import { getAdminDashboard, AdminApiError } from '../../api/admin'
import type { AdminDashboardResponse } from '../../types/admin'
import { useAuth } from '../../hooks/useAuth'
import { getAdminHotels } from '../../api/hotels'

function DashboardPage() {
    const { refreshUser } = useAuth()
    const [dashboard, setDashboard] =
            useState<AdminDashboardResponse | null>(null)

    const [isLoading, setIsLoading] =
            useState<boolean>(true)

    const [errorMessage, setErrorMessage] =
            useState<string | null>(null)
    
    const [errorStatus, setErrorStatus] =
            useState<number | null>(null)
    
    const [retryCount, setRetryCount] =
            useState<number>(0)

    // 登録済み宿泊施設数
    const [hotelCount, setHotelCount] =
        useState<number | null>(null)

    const [hotelCountError, setHotelCountError] =
        useState(false)
    
    const isUnauthorized = errorStatus === 401
    const isForbidden = errorStatus === 403
    const isAuthError = isUnauthorized || isForbidden

    const canShowManagement = !isLoading && !errorMessage && dashboard !== null
    
    useEffect(() => {
        const controller = new AbortController()
        const fetchDashboard = async () => {
            try {
                const data = await getAdminDashboard(
                    controller.signal
                )
                if (controller.signal.aborted) return

                setDashboard(data)

                // 登録済み宿泊施設数を取得
                try {
                    const hotelData = await getAdminHotels(
                        { page: 1 },
                        controller.signal,
                    )

                    if (!controller.signal.aborted) {
                        setHotelCount(hotelData.pagination.total_count)
                        setHotelCountError(false)
                    }
                } catch {
                    if (!controller.signal.aborted) {
                        setHotelCount(null)
                        setHotelCountError(true)
                    }
                }
            } catch (error) {
                if (controller.signal.aborted) {
                    return
                }
                setDashboard(null)

                if (error instanceof AdminApiError) {
                    setErrorStatus(error.status)

                    if (error.status === 401) {
                        setErrorMessage(
                            'セッションの有効期限が切れた可能性があります'
                        )
                    } else if (error.status === 403) {
                        setErrorMessage(
                            'この操作を行う権限がありません'
                        )
                    } else {
                        setErrorMessage(error.message)
                    }

                    return
                }
                setErrorStatus(null)

                setErrorMessage(
                    error instanceof Error ? error.message
                    : '管理者ダッシュボードの取得に失敗しました'
                )
            } finally {
                if (!controller.signal.aborted) {
                    setIsLoading(false)
                }
            }
        }
        void fetchDashboard()

        return () => {
            controller.abort()
        }
    }, [retryCount])

    // 管理者ダッシュボードAPIの再試行
    const handleRetry = () => {
        if (isLoading || isAuthError) {
            return
        }

        setErrorMessage(null)
        setErrorStatus(null)
        setDashboard(null)
        setHotelCount(null)
        setHotelCountError(false)
        setIsLoading(true)
        setRetryCount((prev) => prev + 1)
    }

    // 認証状態・管理者権限の再確認
    const handleAuthRetry = async () => {
        if (isLoading || !isAuthError) {
            return
        }
        await refreshUser()
    }

    return (
        <div className="flex min-h-svh flex-col bg-onevel-cream">
            <Header />

            { /* 管理者ダッシュボード */}

            <main className="mx-auto w-full max-w-7xl flex-1 px-4 py-8
                             sm:px-6 lg:px-8 lg:py-12">

                {/* ページタイトル */}
                <h1 className="mb-6 text-2xl font-bold text-green-800 sm:text-3xl">
                    管理者ダッシュボード
                </h1>

                <div className="mb-6 grid grid-cols-1 gap-6
                                auto-rows-fr md:grid-cols-2">

                {/* 管理者専用ページの表示 */}
                <section
                    className={`rounded-xl bg-white p-6 shadow-sm
                                ${!canShowManagement ? 'md:col-span-2' : ''}`}
                    aria-label="管理者権限の確認"
                >
                    <div className="mb-4 flex items-center gap-3">
                        <svg
                            xmlns="http://www.w3.org/2000/svg"
                            viewBox="0 0 24 24"
                            fill="none"
                            stroke="currentColor"
                            strokeWidth="1.8"
                            strokeLinecap="round"
                            strokeLinejoin="round"
                            className="h-8 w-8 text-green-700"
                            aria-hidden="true">
                                <path d="M12 22s8-4 8-11V5l-8-3-8 3v6c0 7 8 11 8 11" />
                                <path d="m9 12 2 2 4-4" />
                        </svg>

                        <h2 className="text-xl font-bold text-green-800">
                            管理者専用ページ
                        </h2>
                    </div>

                    {isLoading && (
                        <div className="flex min-h-[200px] flex-col items-center justify-center px-4 py-8 text-center"
                             role="status" aria-live="polite">
                                <div className="mb-4 h-10 w-10 animate-spin rounded-full border-4 border-green-200
                                                border-t-green-700 motion-reduce:animate-none"
                                                aria-hidden="true" />
                             
                          <p className="font-medium text-green-800">
                             管理者ダッシュボードの情報を取得中...
                          </p>
                          <p className="mt-2 text-sm text-gray-600">
                            しばらくお待ちください
                          </p>
                        </div>
                    )}

                    {!isLoading && errorMessage && (
                        <div className="flex min-h-[200px] flex-col items-center justify-center px-4 py-8 text-center">
                            <svg
                                xmlns="http://www.w3.org/2000/svg"
                                viewBox="0 0 24 24"
                                fill="none"
                                stroke="currentColor"
                                strokeWidth="1.8"
                                strokeLinecap="round"
                                strokeLinejoin="round"
                                className="mb-4 h-12 w-12 text-red-500"
                                aria-hidden="true">
                                <circle cx="12" cy="12" r="10" />
                                <path d="M12 8v4" />
                                <path d="M12 16h.01" />
                            </svg>

                            <h3 className="mb-2 text-lg font-bold text-gray-800">
                                {isUnauthorized 
                                    ? 'ログイン状態を確認できませんでした'
                                    : isForbidden
                                        ? '管理者権限を確認できませんでした'
                                        : '情報を取得できませんでした' }                             
                            </h3>

                            <p
                                className="mb-2 text-sm text-red-600"
                                role="alert">
                                {errorMessage}
                            </p>

                            <p className="mb-6 text-sm text-gray-600">
                                {isAuthError
                                    ? '現在のログイン状態と権限を再確認してください'
                                    : '通信環境をご確認のうえ、再試行してください'}
                            </p>

                            <button
                                type="button"
                                onClick={() => {
                                    if (isAuthError) {
                                        void handleAuthRetry()
                                    } else {
                                        handleRetry()
                                    }
                                }}
                                disabled={isLoading}
                                className="inline-flex w-full items-center justify-center gap-2 rounded-lg bg-green-700 px-6 py-3 
                                           font-medium text-white transition-colors hover:bg-green-800 focus-visible:outline-2 
                                           focus-visible:outline-offset-2 focus-visible:outline-green-700 disabled:cursor-not-allowed 
                                           disabled:opacity-50 sm:w-auto">
                                <svg
                                    xmlns="http://www.w3.org/2000/svg"
                                    viewBox="0 0 24 24"
                                    fill="none"
                                    stroke="currentColor"
                                    strokeWidth="2"
                                    strokeLinecap="round"
                                    strokeLinejoin="round"
                                    className="h-5 w-5"
                                    aria-hidden="true">
                                    <path d="M20 7v5h-5" />
                                    <path d="M4 17v-5h5" />
                                    <path d="M6 8a7 7 0 0 1 12-2l2 6" />
                                    <path d="M18 16a7 7 0 0 1-12 2l-2-6" />
                                </svg>
                             {isAuthError ? '認証状態を再確認' : '再試行' }
                            </button>
                        </div>
                    )}

                    {!isLoading && !errorMessage && dashboard && (
                        <div className="flex items-center gap-3" role="status">
                            <svg
                                xmlns="http://www.w3.org/2000/svg"
                                viewBox="0 0 24 24"
                                fill="none"
                                stroke="currentColor"
                                strokeWidth="2"
                                strokeLinecap="round"
                                strokeLinejoin="round"
                                className="h-6 w-6 shrink-0 text-green-700"
                                aria-hidden="true">
                                    <circle cx="12" cy="12" r="10" />
                                    <path d="m9 12 2 2 4-4" />
                            </svg>

                            <div>
                                <p className="font-medium text-green-800">
                                    管理者権限を確認済み
                                </p>
                                <p className="mt-1 text-sm text-gray-600">
                                     {dashboard.message}
                                </p>
                            </div>                          
                        </div>
                    )}
                </section>

                {/* 管理メニュー */}
                {canShowManagement && (
                    <>
                        {/* 登録済み宿泊施設数 */}
                        <section className="rounded-xl bg-white p-6 shadow-sm">
                            <div className="mb-4 flex items-center gap-3">
                                <div className="rounded-lg bg-green-100 p-3">
                                    <svg
                                        xmlns="http://www.w3.org/2000/svg"
                                        viewBox="0 0 24 24"
                                        fill="none"
                                        stroke="currentColor"
                                        strokeWidth="1.8"
                                        strokeLinecap="round"
                                        strokeLinejoin="round"
                                        className="h-6 w-6 text-green-700"
                                        aria-hidden="true">
                                            <path d="M3 21h18" />
                                            <path d="M5 21V7l8-4v18" />
                                            <path d="M13 9h6v12" />
                                            <path d="M9 9v.01M9 12v.01M9 15v.01M9 18v.01" />
                                            <path d="M16 12v.01M16 15v.01M16 18v.01" />
                                    </svg>
                                </div>

                                <h2 className="font-bold text-gray-800">
                                    登録済み宿泊施設
                                </h2>
                            </div>

                            {hotelCountError ? (
                                <div role="alert">
                                    <p className="mb-2 text-sm text-red-700">
                                        宿泊施設数を取得できませんでした
                                    </p>

                                    <button
                                        type="button"
                                        onClick={handleRetry}
                                        className="text-sm font-medium text-green-700
                                                hover:underline"
                                    >
                                        再試行
                                    </button>
                                </div>
                            ) : hotelCount !== null ? (
                                <>
                                    <p className="mb-2 text-3xl font-bold text-green-800">
                                        {hotelCount.toLocaleString('ja-JP')}

                                        <span className="ml-2 text-base font-normal">
                                            件
                                        </span>
                                    </p>

                                    <p className="text-sm text-gray-500">
                                        現在登録されている宿泊施設数
                                    </p>
                                </>
                            ) : (
                                <p role="status" className="text-sm text-gray-500">
                                    取得中...
                                </p>
                            )}
                        </section>

                        {/* 周辺スポット管理 */}
                        <section className="flex flex-col rounded-xl bg-white p-6 shadow-sm">
                            <div className="mb-4 flex items-center gap-3">

                                <div className="rounded-lg bg-green-100 p-3">
                                    <svg
                                        xmlns="http://www.w3.org/2000/svg"
                                        viewBox="0 0 24 24"
                                        fill="none"
                                        stroke="currentColor"
                                        strokeWidth="1.8"
                                        strokeLinecap="round"
                                        strokeLinejoin="round"
                                        className="h-6 w-6 text-green-700"
                                        aria-hidden="true"
                                    >
                                        <path d="M20 10c0 5-8 11-8 11S4 15 4 10a8 8 0 1 1 16 0Z" />
                                        <circle cx="12" cy="10" r="3" />
                                    </svg>
                                </div>

                                <h2 className="font-bold text-gray-800">
                                    周辺スポット管理
                                </h2>
                            </div>

                            <Link
                                to="/admin/spots"
                                className="mt-auto inline-flex w-full items-center
                                        justify-center rounded-lg bg-green-700
                                        px-6 py-3 font-medium text-white
                                        transition-colors hover:bg-green-800
                                        focus-visible:outline-2
                                        focus-visible:outline-offset-2
                                        focus-visible:outline-green-700"
                            >
                                周辺スポットを管理する
                            </Link>
                        </section>

                        {/* 宿の新規登録 */}
                        <section className="flex flex-col rounded-xl bg-white p-6 shadow-sm">
                            <div className="mb-4 flex items-center gap-3">
                                <div className="rounded-lg bg-green-100 p-3">
                                    <svg
                                        xmlns="http://www.w3.org/2000/svg"
                                        viewBox="0 0 24 24"
                                        fill="none"
                                        stroke="currentColor"
                                        strokeWidth="1.8"
                                        strokeLinecap="round"
                                        strokeLinejoin="round"
                                        className="h-6 w-6 text-green-700"
                                        aria-hidden="true">
                                            <circle cx="12" cy="12" r="10" />
                                            <path d="M12 8v8M8 12h8" />
                                    </svg>
                                </div>

                                <h2 className="font-bold text-gray-800">
                                    宿の新規登録
                                </h2>
                            </div>

                            <Link
                                to="/admin/hotels/new"
                                className="mt-auto inline-flex w-full items-center
                                           justify-center rounded-lg bg-green-700
                                           px-6 py-3 font-medium text-white
                                           transition-colors hover:bg-green-800
                                           focus-visible:outline-2
                                           focus-visible:outline-offset2
                                           focus-visible:outline-green-700">
                                宿を新規登録する
                            </Link>
                        </section>
                    </>
                )}
                </div>

                {/* 登録済み宿泊施設一覧 */}
                {canShowManagement && (
                    <section className="rounded-xl bg-white p-6 shadow-sm">
                        <h2 className="mb-4 text-xl font-bold text-green-800">
                            登録済み宿泊施設一覧
                        </h2>

                        <p className="mb-6 text-sm text-gray-600 sm:text-base">
                            登録済みの宿泊施設を検索し、
                            宿泊施設の詳細確認・編集・削除ができます。
                        </p>

                        <Link
                            to="/admin/hotels"
                            className="inline-flex items-center justify-center
                                    rounded-lg bg-green-700 px-6 py-3
                                    font-medium text-white
                                    hover:bg-green-800
                                    focus-visible:outline-2
                                    focus-visible:outline-offset-2
                                    focus-visible:outline-green-700"
                        >
                            宿一覧を表示する
                        </Link>
                    </section>
                )}

            </main>
        </div>
        )
}

export default DashboardPage