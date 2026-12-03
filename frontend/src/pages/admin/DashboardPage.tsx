import { useEffect, useState } from 'react'
import Header from '../../components/common/Header'
import { getAdminDashboard } from '../../api/admin'
import type { AdminDashboardResponse } from '../../types/admin'

function DashboardPage() {
    const [dashboard, setDashboard] =
            useState<AdminDashboardResponse | null>(null)

    const [isLoading, setIsLoading] =
            useState<boolean>(true)

    const [errorMessage, setErrorMessage] =
            useState<string | null>(null)
    
    useEffect(() => {
        const controller = new AbortController()
        const fetchDashboard = async () => {
            try {
                const data = await getAdminDashboard(
                    controller.signal
                )
                if (!controller.signal.aborted) {
                    setDashboard(data)
                }
            } catch (error) {
                if (controller.signal.aborted) {
                    return
                }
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
    }, [])

    return (
        <div className="flex min-h-svh flex-col bg-green-50">
            <Header />

            <main className="mx-auto w-full max-w-7xl flex-1 px-6 py-12">
                {/* ページタイトル */}
                <h1 className="mb-4 text-3xl font-bold text-green-800">
                    管理者ダッシュボード
                </h1>

                <p className="mb-8 text-gray-600">
                    OneVelの宿泊施設や各種情報を管理するページ
                </p>

                {/* 管理者専用ページの表示 */}
                <section className="rounded-xl bg-white p-6 shadow-sm">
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
                        <p className="mb-4 text-red-600" role="alert">
                            {errorMessage}
                        </p>
                    )}

                    {!isLoading && !errorMessage && dashboard && (
                        <p className="mb-4 text-green-700" role="status">
                            {dashboard.message}
                        </p>
                    )}

                    <div className="border-t border-gray-200 pt-4">
                        <p className="text-sm text-gray-500">
                            宿泊施設の管理機能は今後追加
                        </p>
                    </div>
                </section>
            </main>
        </div>
    )
}

export default DashboardPage