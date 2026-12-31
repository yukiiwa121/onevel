import { useEffect, useState } from 'react'
import { Link, useParams } from 'react-router'
import Header from '../../components/common/Header'
import HotelForm from '../../components/admin/hotels/HotelForm'
import { getAdminHotel, HotelApiError } from '../../api/hotels'
import { getHotelMasterData, MasterApiError } from '../../api/masters'
import { convertHotelDetailToFormData } from '../../utils/hotelFormData'
import type { HotelDetail } from '../../types/hotel'
import type { HotelMasterData } from '../../types/master'
import { useAuth } from '../../hooks/useAuth'

// URLから取得した宿IDの検証
function parseHotelId(id: string | undefined): number | null {
    if (!id || !/^[1-9]\d*$/.test(id)) {
        return null
    }

    const hotelId = Number(id)

    return Number.isSafeInteger(hotelId) ? hotelId : null
}

function HotelEditPage() {
    const { id } = useParams()
    const hotelId = parseHotelId(id)

    return (
        <HotelEditContent
            key={id}
            hotelId={hotelId}
        />
    )
}

type HotelEditContentProps = {
    hotelId: number | null
}

function HotelEditContent({ hotelId }: HotelEditContentProps) {

    const { refreshUser } = useAuth()

    const [hotel, setHotel] = useState<HotelDetail | null>(null)

    const [masterData, setMasterData] =
        useState<HotelMasterData | null>(null)

    const [isLoading, setIsLoading] = useState(hotelId !== null)
    const [errorMessage, setErrorMessage] = useState('')
    const [errorStatus, setErrorStatus] = useState<number | null>(null)
    const [retryCount, setRetryCount] = useState(0)

    // 宿詳細情報・マスターデータの取得
    useEffect(() => {
        if (hotelId === null) return

        const controller = new AbortController()

        async function loadHotelDetail(id: number) {
            try {
                const [hotelResponse, masters] = await Promise.all([
                    getAdminHotel(id, controller.signal),
                    getHotelMasterData(controller.signal),
                ])

                if (controller.signal.aborted) return

                // 取得した宿IDの確認
                if (hotelResponse.hotel.id !== id) {
                    throw new Error(
                        '取得した宿情報が指定された宿IDと一致しません',
                    )
                }

                // 必要なマスターデータの確認
                if (
                    masters.prefectures.length === 0 ||
                    masters.experiences.length === 0 ||
                    masters.dog_breeds.length === 0
                ) {
                    throw new Error(
                        '宿編集に必要なマスターデータが不足しています',
                    )
                }

                setHotel(hotelResponse.hotel)
                setMasterData(masters)

            } catch (error) {
                if (controller.signal.aborted) return

                setHotel(null)
                setMasterData(null)

                if (
                    error instanceof HotelApiError ||
                    error instanceof MasterApiError
                ) {
                    // マスター取得側の404は宿の不存在と区別する
                    setErrorStatus(
                        error instanceof MasterApiError &&
                        error.status === 404
                            ? null
                            : error.status,
                    )

                    if (error.status === 401) {
                        setErrorMessage(
                            'セッションの有効期限が切れた可能性があります',
                        )

                    } else if (error.status === 403) {
                        setErrorMessage(
                            'この操作を行う権限がありません',
                        )

                    } else if (
                        error instanceof HotelApiError &&
                        error.status === 404
                    ) {
                        setErrorMessage(
                            '指定された宿泊施設が見つかりませんでした',
                        )

                    } else {
                        setErrorMessage(error.message)
                    }

                } else {
                    setErrorStatus(null)

                    setErrorMessage(
                        error instanceof Error
                            ? error.message
                            : '宿編集情報の取得に失敗しました',
                    )
                }

            } finally {
                if (!controller.signal.aborted) {
                    setIsLoading(false)
                }
            }
        }

        void loadHotelDetail(hotelId)

        return () => {
            controller.abort()
        }

    }, [hotelId, retryCount])

    // 宿詳細情報の再取得
    function handleRetry() {
        if (hotelId === null) return

        setIsLoading(true)
        setErrorMessage('')
        setErrorStatus(null)
        setHotel(null)
        setMasterData(null)
        setRetryCount((prev) => prev + 1)
    }

    // 認証状態の再確認
    async function handleAuthRetry() {
        await refreshUser()
    }

    const isUnauthorized = errorStatus === 401
    const isForbidden = errorStatus === 403
    const isNotFound = errorStatus === 404

    // 編集フォームの表示条件
    const canShowForm =
        hotelId !== null &&
        !isLoading &&
        !errorMessage &&
        hotel !== null &&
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
                               gap-2 text-sm text-gray-600">

                    <Link
                        to="/admin/dashboard"
                        className="text-green-700 hover:underline">
                        管理者ダッシュボード
                    </Link>

                    <span aria-hidden="true">/</span>

                    <Link
                        to="/admin/hotels"
                        className="text-green-700 hover:underline">
                        宿一覧
                    </Link>

                    <span aria-hidden="true">/</span>

                    {hotelId !== null && (
                        <>
                            <Link
                                to={`/admin/hotels/${hotelId}`}
                                className="text-green-700 hover:underline">
                                宿詳細
                            </Link>

                            <span aria-hidden="true">/</span>
                        </>
                    )}

                    <span aria-current="page">
                        宿編集
                    </span>
                </nav>

                {/* ページタイトル */}
                <div className="mb-8">
                    <h1 className="mb-2 text-2xl font-bold
                                   text-green-800 sm:text-3xl">
                        宿泊施設の編集
                    </h1>

                    <p className="text-sm text-gray-600 sm:text-base">
                        登録済みの宿泊施設の情報を編集できます。
                    </p>
                </div>

                {/* 不正な宿ID */}
                {hotelId === null && (
                    <section className="rounded-xl border border-red-200
                                        bg-red-50 p-6">

                        <p role="alert" className="text-red-700">
                            宿IDが不正です。
                        </p>
                    </section>
                )}

                {/* 宿詳細情報の読み込み */}
                {isLoading && (
                    <section
                        role="status"
                        className="rounded-xl bg-white p-6 shadow-sm">

                        <p className="text-center text-gray-600">
                            宿情報を取得しています...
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

                        {isUnauthorized && (
                            <button
                                type="button"
                                onClick={handleAuthRetry}
                                className="rounded-lg bg-green-700
                                        px-6 py-3 font-medium text-white
                                        hover:bg-green-800">
                                認証状態を確認する
                            </button>
                        )}

                        {!isUnauthorized &&
                        !isForbidden &&
                        !isNotFound && (
                            <button
                                type="button"
                                onClick={handleRetry}
                                className="rounded-lg bg-green-700
                                        px-6 py-3 font-medium text-white
                                        hover:bg-green-800">
                                再取得する
                            </button>
                        )}
                    </section>
                )}

                {/* 宿編集フォーム */}
                {canShowForm && hotel && masterData && (
                    <div className="space-y-6">

                        {/* 編集対象の宿情報 */}
                        <section className="rounded-xl bg-white p-6 shadow-sm">

                            <p className="mb-2 text-sm text-gray-500">
                                宿ID：{hotel.id}
                            </p>

                            <h2 className="break-words text-xl
                                        font-bold text-green-800">
                                {hotel.name}
                            </h2>

                            <p className="mt-2 text-sm text-gray-600">
                                現在の公開状態：
                                <span className={
                                    hotel.published
                                        ? 'font-medium text-green-700'
                                        : 'font-medium text-gray-600'
                                }>
                                    {hotel.published ? '公開中' : '非公開'}
                                </span>
                            </p>
                        </section>

                        {/* 共通フォーム */}
                        <HotelForm
                            key={hotel.id}
                            masterData={masterData}
                            mode="edit"
                            hotelId={hotel.id}
                            initialValues={convertHotelDetailToFormData(hotel)}
                        />
                    </div>
                )}

                {/* 戻るボタン */}
                {!canShowForm && (
                    <div className="mt-8 text-center">
                        <Link
                            to={
                                hotelId === null || isNotFound
                                    ? '/admin/hotels'
                                    : `/admin/hotels/${hotelId}`
                            }
                            className="inline-flex rounded-lg border
                                    border-green-700 bg-white px-6 py-3
                                    font-medium text-green-700
                                    hover:bg-green-50">

                            {hotelId === null || isNotFound
                                ? '宿一覧へ戻る'
                                : '宿詳細へ戻る'}
                        </Link>
                    </div>
                )}

            </main>
        </div>
    )
}

export default HotelEditPage
