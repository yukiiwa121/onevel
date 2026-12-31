import { useEffect, useState } from 'react'
import { Link } from 'react-router'
import Header from '../../components/common/Header'
import { getSpotMasterData } from '../../api/masters'
import type { SpotMasterData } from '../../types/master'
import SpotForm from '../../components/admin/spots/SpotForm'

function SpotCreatePage() {
    const [masterData, setMasterData] =
        useState<SpotMasterData | null>(null)

    const [isLoading, setIsLoading] = useState(true)
    const [errorMessage, setErrorMessage] = useState('')
    const [retryCount, setRetryCount] = useState(0)

    // マスターデータの取得
    useEffect(() => {
        const controller = new AbortController()

        async function loadMasterData() {
            try {
                const data = await getSpotMasterData(
                controller.signal,
            )

                if (controller.signal.aborted) return

                // 必要なマスターデータが存在するか確認
                if (
                    data.prefectures.length === 0 ||
                    data.spot_categories.length === 0
                ) {
                    throw new Error(
                        'スポット登録に必要なマスターデータが不足しています',
                    )
                }

                setMasterData(data)
            } catch (error) {
                if (controller.signal.aborted) return

                setMasterData(null)

                setErrorMessage(
                    error instanceof Error
                        ? error.message
                        : 'マスターデータの取得に失敗しました',
                )
            } finally {
                if (!controller.signal.aborted) {
                    setIsLoading(false)
                }
            }
        }

        void loadMasterData()

        return () => {
            controller.abort()
        }
    }, [retryCount])

    // マスターデータの再取得
    function handleRetry() {
        setIsLoading(true)
        setErrorMessage('')
        setMasterData(null)
        setRetryCount((prev) => prev + 1)
    }

    // フォーム表示条件
    const canShowForm =
        !isLoading &&
        !errorMessage &&
        masterData !== null

    return (
        <div className="flex min-h-svh flex-col bg-onevel-cream">
            <Header />

            <main className="mx-auto w-full max-w-5xl flex-1
                            px-4 py-8 sm:px-6 lg:px-8 lg:py-12">

                {/* パンくずリスト */}
                <nav
                    aria-label="パンくずリスト"
                    className="mb-6 flex flex-wrap items-center
                            gap-2 text-sm text-gray-600"
                >
                    <Link
                        to="/admin/dashboard"
                        className="text-green-700 hover:underline"
                    >
                        管理者ダッシュボード
                    </Link>

                    <span aria-hidden="true">/</span>

                    <Link
                        to="/admin/spots"
                        className="text-green-700 hover:underline"
                    >
                        周辺スポット一覧
                    </Link>

                    <span aria-hidden="true">/</span>

                    <span aria-current="page">
                        新規登録
                    </span>
                </nav>

                {/* ページタイトル */}
                <div className="mb-8">
                    <h1 className="mb-2 text-2xl font-bold
                                text-green-800 sm:text-3xl">
                        周辺スポット新規登録
                    </h1>

                    <p className="text-sm text-gray-600 sm:text-base">
                        宿の周辺にあるスポットの情報を入力してください。
                    </p>
                </div>

                {/* ローディング表示 */}
                {isLoading && (
                    <section
                        role="status"
                        className="rounded-xl bg-white p-6 shadow-sm">

                        <p className="text-center text-gray-600">
                            スポット登録に必要なデータを取得しています...
                        </p>
                    </section>
                )}

                {/* エラー表示 */}
                {!isLoading && errorMessage && (
                    <section className="rounded-xl border border-red-200
                                        bg-red-50 p-6">

                        <h2 className="mb-2 font-bold text-red-800">
                            データの取得に失敗しました
                        </h2>

                        <p
                            role="alert"
                            className="mb-4 text-sm text-red-700">
                            {errorMessage}
                        </p>

                        <button
                            type="button"
                            onClick={handleRetry}
                            className="rounded-lg bg-green-700
                                       px-6 py-3 font-medium text-white
                                       hover:bg-green-800">
                            再取得する
                        </button>
                    </section>
                )}

                {/* スポット登録フォーム */}
                {canShowForm && masterData && (
                    <SpotForm
                        masterData={masterData}
                        mode="create"
                    />
                )}

            </main>
        </div>
    )
}

export default SpotCreatePage
