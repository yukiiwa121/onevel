import { useEffect, useRef,  useState } from 'react'
import { Link, useNavigate, useParams } from 'react-router'
import Header from '../../components/common/Header'
import HotelDeleteDialog from '../../components/admin/hotels/HotelDeleteDialog'
import { getAdminHotel, deleteHotel, HotelApiError } from '../../api/hotels'
import { getHotelMasterData, MasterApiError } from '../../api/masters'
import type { HotelDetail } from '../../types/hotel'
import type { HotelMasterData } from '../../types/master'
import { useAuth } from '../../hooks/useAuth'
import type { ReactNode } from 'react'


// 宿詳細の各セクション
type DetailSectionProps = {
    title: string
    children: ReactNode
}

function DetailSection({ title, children }: DetailSectionProps) {
    return (
        <section className="rounded-xl bg-white p-6 shadow-sm">
            <h2 className="mb-4 border-b border-gray-200 pb-3
                           text-lg font-bold text-green-800">
                {title}
            </h2>

            {children}
        </section>
    )
}

// 宿詳細の各表示項目
type DetailItemProps = {
    label: string
    value: string | number | null
}

function DetailItem({ label, value }: DetailItemProps) {
    const hasValue =
        value !== null &&
        String(value).trim() !== ''

    return (
        <div className="border-b border-gray-100 py-3">
            <dt className="mb-1 text-sm font-medium text-gray-500">
                {label}
            </dt>

            <dd className="whitespace-pre-wrap break-words
                           text-sm text-gray-900">
                {hasValue ? value : '未登録'}
            </dd>
        </div>
    )
}

// 犬の受け入れ可否
function AcceptanceStatus({ accepted }: { accepted: boolean }) {
    return (
        <span className={
            accepted
                ? 'font-medium text-green-700'
                : 'font-medium text-red-700'
        }>
            {accepted ? '受け入れ可' : '受け入れ不可'}
        </span>
    )
}

// 安全な外部リンクの表示
function DetailExternalLink({ url }: { url: string | null }) {
    if (!url || !url.trim()) {
        return <span className="text-gray-500">未登録</span>
    }

    let parsedUrl: URL

    try {
        parsedUrl = new URL(url)
    } catch {
        return <span className="break-all">{url}</span>
    }

    if (
        !['http:', 'https:'].includes(parsedUrl.protocol) ||
        parsedUrl.username ||
        parsedUrl.password
    ) {
        return <span className="break-all">{url}</span>
    }

    return (
        <a
            href={parsedUrl.href}
            target="_blank"
            rel="noopener noreferrer"
            className="break-all text-green-700 hover:underline">
            {url}
        </a>
    )
}


// URLから取得した宿IDの検証
function parseHotelId(id: string | undefined): number | null {
    if (!id || !/^[1-9]\d*$/.test(id)) {
        return null
    }

    const hotelId = Number(id)

    return Number.isSafeInteger(hotelId) ? hotelId : null
}

function HotelDetailPage() {
    const { id } = useParams()
    const hotelId = parseHotelId(id)

    return (
        <HotelDetailContent
            key={id}
            hotelId={hotelId}
        />
    )
}

type HotelDetailContentProps = {
    hotelId: number | null
}

function HotelDetailContent({ hotelId }: HotelDetailContentProps) {
    const { refreshUser } = useAuth()
    const navigate = useNavigate()

    const [hotel, setHotel] = useState<HotelDetail | null>(null)

    const [masterData, setMasterData] =
        useState<HotelMasterData | null>(null)

    const [isLoading, setIsLoading] = useState(hotelId !== null)
    const [errorMessage, setErrorMessage] = useState('')
    const [errorStatus, setErrorStatus] = useState<number | null>(null)
    const [retryCount, setRetryCount] = useState(0)

    // 宿削除処理
    const [isDeleteDialogOpen, setIsDeleteDialogOpen] =
        useState(false)

    const [isDeleting, setIsDeleting] = useState(false)

    const [deleteErrorMessage, setDeleteErrorMessage] =
        useState('')

    const [deleteErrorStatus, setDeleteErrorStatus] =
        useState<number | null>(null)

    // 削除APIの二重送信防止
    const deletingRef = useRef(false)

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
                        '宿詳細の表示に必要なマスターデータが不足しています',
                    )
                }

                setHotel(hotelResponse.hotel)
                setMasterData(masters)
                // 宿情報の取得成功後に削除エラーを解除
                setDeleteErrorMessage('')
                setDeleteErrorStatus(null)
            } catch (error) {
                if (controller.signal.aborted) return

                setHotel(null)
                setMasterData(null)

                if (
                    error instanceof HotelApiError ||
                    error instanceof MasterApiError
                ) {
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
                            : '宿詳細情報の取得に失敗しました',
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

    // 削除確認モーダルを閉じる
    function handleOpenDeleteDialog() {
        if (hotel === null || deletingRef.current) return

        setIsDeleteDialogOpen(true)
    }

    // 削除確認モーダルを閉じる
    function handleCloseDeleteDialog() {
        if (deletingRef.current) return

        setIsDeleteDialogOpen(false)
    }

    // 削除失敗後の宿登録状況の確認
    async function handleCheckDeleteStatus() {
        if (deletingRef.current) return

        setIsDeleteDialogOpen(false)

        // 宿が存在しない場合は宿一覧へ戻る
        if (deleteErrorStatus === 404) {
            navigate('/admin/hotels', {
                replace: true,
            })
            return
        }

        // 認証状態・管理者権限の再確認
        if (
            deleteErrorStatus === 401 ||
            deleteErrorStatus === 403
        ) {
            await refreshUser()
            return
        }

        // その他のエラーは宿詳細情報を再取得
        handleRetry()
    }

    // 宿の削除
    async function handleDeleteHotel() {
        if (
            hotel === null ||
            !isDeleteDialogOpen ||
            deletingRef.current ||
            deleteErrorMessage
        ) {
            return
        }

        // 二重送信の防止
        deletingRef.current = true
        setIsDeleting(true)
        setDeleteErrorMessage('')
        setDeleteErrorStatus(null)

        try {
            await deleteHotel(hotel.id)

            // 削除成功後は宿一覧へ遷移
            navigate('/admin/hotels', {
                replace: true,
            })
        } catch (error) {
            if (error instanceof HotelApiError) {
                setDeleteErrorStatus(error.status)

                if (error.status === 401) {
                    setDeleteErrorMessage(
                        'セッションの有効期限が切れた可能性があります',
                    )
                } else if (error.status === 403) {
                    setDeleteErrorMessage(
                        '宿を削除する権限がありません',
                    )
                } else if (error.status === 404) {
                    setDeleteErrorMessage(
                        '指定された宿泊施設が見つかりませんでした。' +
                        'すでに削除されている可能性があります。',
                    )
                } else {
                    setDeleteErrorMessage(error.message)
                }
            } else {
                setDeleteErrorStatus(null)

                setDeleteErrorMessage(
                    error instanceof Error
                        ? error.message
                        : '宿の削除に失敗しました',
                )
            }
        } finally {
            deletingRef.current = false
            setIsDeleting(false)
        }
    }

    const isUnauthorized = errorStatus === 401
    const isForbidden = errorStatus === 403
    const isNotFound = errorStatus === 404

    // 宿詳細情報の表示条件
    const canShowHotel =
        hotelId !== null &&
        !isLoading &&
        !errorMessage &&
        hotel !== null &&
        masterData !== null

    // 都道府県名の取得
    function getPrefectureName(prefectureId: number): string {
        return masterData?.prefectures.find(
            (prefecture) => prefecture.id === prefectureId,
        )?.name ?? `不明な都道府県（ID：${prefectureId}）`
    }

    // 体験カテゴリー名の取得
    function getExperienceName(experienceId: number): string {
        return masterData?.experiences.find(
            (experience) => experience.id === experienceId,
        )?.name ?? `不明なカテゴリー（ID：${experienceId}）`
    }

    // 犬種名の取得
    function getDogBreedName(dogBreedId: number): string {
        return masterData?.dog_breeds.find(
            (dogBreed) => dogBreed.id === dogBreedId,
        )?.name ?? `不明な犬種（ID：${dogBreedId}）`
    }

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

                    <span aria-current="page">
                        宿詳細
                    </span>
                </nav>

                {/* ページタイトル */}
                <div className="mb-8">
                    <h1 className="mb-2 text-2xl font-bold
                                   text-green-800 sm:text-3xl">
                        宿泊施設の詳細
                    </h1>

                    <p className="text-sm text-gray-600 sm:text-base">
                        登録済みの宿泊施設の情報を確認できます。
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

                {/* ローディング表示 */}
                {isLoading && (
                    <section
                        role="status"
                        className="rounded-xl bg-white p-6 shadow-sm">

                        <p className="text-center text-gray-600">
                            宿詳細情報を取得しています...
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


                {/* 宿詳細情報 */}
                {canShowHotel && hotel && masterData && (
                    <div className="space-y-6">

                        {/* 宿概要 */}
                        <section className="rounded-xl bg-white p-6 shadow-sm">
                            <div className="flex flex-wrap items-start
                                            justify-between gap-4">

                                <div className="min-w-0">
                                    <p className="mb-2 text-sm text-gray-500">
                                        宿ID：{hotel.id}
                                    </p>

                                    <h2 className="break-words text-xl
                                                font-bold text-green-800">
                                        {hotel.name}
                                    </h2>

                                    <p className="mt-2 text-sm text-gray-600">
                                        {getPrefectureName(hotel.prefecture_id)}
                                    </p>
                                </div>

                                <div className="flex flex-col items-end gap-3">

                                    {/* 公開状態 */}
                                    <span className={
                                        hotel.published
                                            ? 'rounded-full bg-green-100 px-3 py-1 text-sm font-medium text-green-800'
                                            : 'rounded-full bg-gray-100 px-3 py-1 text-sm font-medium text-gray-600'
                                    }>
                                        {hotel.published ? '公開中' : '非公開'}
                                    </span>

                                    {/* 操作ボタン */}
                                    <div className="flex flex-wrap justify-end gap-3">

                                        {/* 削除ボタン */}
                                        <button
                                            type="button"
                                            onClick={handleOpenDeleteDialog}
                                            disabled={isDeleting}
                                            className="inline-flex items-center
                                                       justify-center rounded-lg
                                                       border border-red-700
                                                       bg-white px-6 py-3
                                                       text-sm font-medium text-red-700
                                                       hover:bg-red-50
                                                       disabled:cursor-not-allowed
                                                       disabled:opacity-50">
                                            宿を削除する
                                        </button>

                                        {/* 編集ボタン */}
                                        <Link
                                            to={`/admin/hotels/${hotel.id}/edit`}
                                            className="inline-flex items-center justify-center
                                                       rounded-lg bg-green-700 px-6 py-3
                                                       text-sm font-medium text-white
                                                       hover:bg-green-800">
                                            宿情報を編集する
                                        </Link>
                                    </div>
                                </div>
                            </div>
                        </section>

                        {/* 宿画像 */}
                        <DetailSection title="宿画像">
                            {hotel.hotel_images.length === 0 ? (
                                <p className="text-sm text-gray-500">
                                    宿画像は登録されていません。
                                </p>
                            ) : (
                                <div className="grid grid-cols-1 gap-4
                                                sm:grid-cols-2 lg:grid-cols-3">

                                    {hotel.hotel_images.map((image) => (
                                        <div
                                            key={image.id}
                                            className="overflow-hidden rounded-lg
                                                    border border-gray-200">

                                            <img
                                                src={image.image_url}
                                                alt={
                                                    image.caption?.trim() ||
                                                    `${hotel.name}の宿画像`
                                                }
                                                loading="lazy"
                                                className="aspect-[4/3] w-full
                                                        object-cover"
                                            />

                                            <div className="space-y-2 p-3">
                                                {image.is_primary && (
                                                    <span className="inline-block
                                                                    rounded bg-green-100
                                                                    px-2 py-1 text-xs
                                                                    font-medium text-green-800">
                                                        メイン画像
                                                    </span>
                                                )}

                                                <p className="text-xs text-gray-500">
                                                    表示順：{image.sort_order}
                                                </p>

                                                <p className="text-sm text-gray-700">
                                                    {image.experience_id === null
                                                        ? 'カテゴリー未設定'
                                                        : getExperienceName(
                                                            image.experience_id,
                                                        )}
                                                </p>

                                                <p className="whitespace-pre-wrap
                                                            break-words text-sm
                                                            text-gray-600">
                                                    {image.caption?.trim()
                                                        ? image.caption
                                                        : '説明未登録'}
                                                </p>
                                            </div>
                                        </div>
                                    ))}
                                </div>
                            )}
                        </DetailSection>

                        {/* 基本情報 */}
                        <DetailSection title="基本情報">
                            <dl className="grid grid-cols-1 gap-x-6 sm:grid-cols-2">
                                <DetailItem
                                    label="宿名"
                                    value={hotel.name}
                                />

                                <DetailItem
                                    label="都道府県"
                                    value={getPrefectureName(hotel.prefecture_id)}
                                />

                                <DetailItem
                                    label="住所"
                                    value={hotel.address}
                                />

                                <DetailItem
                                    label="電話番号"
                                    value={hotel.phone}
                                />

                                <DetailItem
                                    label="緯度"
                                    value={hotel.latitude}
                                />

                                <DetailItem
                                    label="経度"
                                    value={hotel.longitude}
                                />

                                <div className="sm:col-span-2">
                                    <DetailItem
                                        label="宿の紹介"
                                        value={hotel.description}
                                    />
                                </div>
                            </dl>
                        </DetailSection>

                        {/* 体験カテゴリー */}
                        <DetailSection title="体験カテゴリー">
                            {hotel.hotel_experiences.length === 0 ? (
                                <p className="text-sm text-gray-500">
                                    体験カテゴリーは登録されていません。
                                </p>
                            ) : (
                                <div className="space-y-4">
                                    {hotel.hotel_experiences.map((experience) => (
                                        <div
                                            key={experience.id}
                                            className="rounded-lg border
                                                    border-green-200 bg-green-50 p-4">

                                            <h3 className="mb-2 font-bold text-green-800">
                                                {getExperienceName(
                                                    experience.experience_id,
                                                )}
                                            </h3>

                                            <p className="whitespace-pre-wrap
                                                        break-words text-sm text-gray-700">
                                                {experience.description}
                                            </p>
                                        </div>
                                    ))}
                                </div>
                            )}
                        </DetailSection>

                        {/* 愛犬の受け入れ条件 */}
                        <DetailSection title="愛犬の受け入れ条件">

                            <h3 className="mb-3 font-bold text-gray-700">
                                サイズ別受け入れ条件
                            </h3>

                            <dl className="grid grid-cols-1 gap-3 sm:grid-cols-2">
                                {[
                                    {
                                        label: '小型犬',
                                        accepted: hotel.accepts_small_dogs,
                                    },
                                    {
                                        label: '中型犬',
                                        accepted: hotel.accepts_medium_dogs,
                                    },
                                    {
                                        label: '大型犬',
                                        accepted: hotel.accepts_large_dogs,
                                    },
                                    {
                                        label: '超大型犬',
                                        accepted: hotel.accepts_giant_dogs,
                                    },
                                ].map(({ label, accepted }) => (
                                    <div
                                        key={label}
                                        className="flex items-center justify-between
                                                gap-3 rounded-lg border
                                                border-gray-200 p-3 text-sm">

                                        <dt>{label}</dt>

                                        <dd>
                                            <AcceptanceStatus accepted={accepted} />
                                        </dd>
                                    </div>
                                ))}
                            </dl>

                            <div className="mt-6 border-t border-gray-200 pt-6">
                                <h3 className="mb-2 font-bold text-gray-700">
                                    犬種別受け入れ条件
                                </h3>

                                <p className="mb-4 text-sm text-gray-600">
                                    犬種別の個別設定は、サイズ別の受け入れ条件より
                                    優先されます。
                                </p>

                                {hotel.hotel_dog_acceptances.length === 0 ? (
                                    <p className="text-sm text-gray-500">
                                        犬種別の個別設定はありません。
                                        サイズ別の受け入れ条件に従います。
                                    </p>
                                ) : (
                                    <div className="space-y-3">
                                        {hotel.hotel_dog_acceptances.map((acceptance) => (
                                            <div
                                                key={acceptance.id}
                                                className="rounded-lg border
                                                        border-gray-200 p-4">

                                                <div className="flex flex-wrap
                                                                items-center
                                                                justify-between gap-2">

                                                    <h4 className="font-medium text-gray-900">
                                                        {getDogBreedName(
                                                            acceptance.dog_breed_id,
                                                        )}
                                                    </h4>

                                                    <AcceptanceStatus
                                                        accepted={acceptance.accepted}
                                                    />
                                                </div>

                                                {acceptance.accepted && (
                                                    <dl className="mt-3 grid grid-cols-1
                                                                gap-x-6 sm:grid-cols-2">

                                                        <DetailItem
                                                            label="頭数制限"
                                                            value={
                                                                acceptance.max_dogs === null
                                                                    ? null
                                                                    : `${acceptance.max_dogs}頭`
                                                            }
                                                        />

                                                        <DetailItem
                                                            label="体重制限"
                                                            value={acceptance.weight_limit}
                                                        />

                                                        <div className="sm:col-span-2">
                                                            <DetailItem
                                                                label="備考"
                                                                value={acceptance.notes}
                                                            />
                                                        </div>
                                                    </dl>
                                                )}
                                            </div>
                                        ))}
                                    </div>
                                )}
                            </div>
                        </DetailSection>

                        {/* 愛犬の宿泊条件 */}
                        <DetailSection title="愛犬の宿泊条件">
                            <dl>
                                <DetailItem
                                    label="宿泊条件"
                                    value={hotel.dog_stay_conditions}
                                />
                            </dl>
                        </DetailSection>

                        {/* 客室・料金 */}
                        <DetailSection title="客室・料金">
                            <dl className="grid grid-cols-1 gap-x-6 sm:grid-cols-2">

                                <div className="sm:col-span-2">
                                    <DetailItem
                                        label="料金概要"
                                        value={hotel.price_summary}
                                    />
                                </div>

                                <div className="sm:col-span-2">
                                    <DetailItem
                                        label="愛犬の追加料金"
                                        value={hotel.dog_additional_fee}
                                    />
                                </div>

                                <DetailItem
                                    label="チェックイン"
                                    value={hotel.check_in}
                                />

                                <DetailItem
                                    label="チェックアウト"
                                    value={hotel.check_out}
                                />
                            </dl>
                        </DetailSection>

                        {/* 愛犬用設備・アメニティ */}
                        <DetailSection title="愛犬用設備・アメニティ">
                            <dl>
                                <DetailItem
                                    label="愛犬用設備"
                                    value={hotel.dog_facilities}
                                />

                                <DetailItem
                                    label="愛犬用アメニティ"
                                    value={hotel.dog_amenities}
                                />
                            </dl>
                        </DetailSection>

                        {/* 人用設備・アメニティ */}
                        <DetailSection title="人用設備・アメニティ">
                            <dl>
                                <DetailItem
                                    label="設備"
                                    value={hotel.facilities}
                                />

                                <DetailItem
                                    label="アメニティ"
                                    value={hotel.amenities}
                                />

                                <DetailItem
                                    label="駐車場"
                                    value={hotel.parking_info}
                                />

                                <DetailItem
                                    label="アクセス"
                                    value={hotel.access_info}
                                />
                            </dl>
                        </DetailSection>

                        {/* 外部リンク */}
                        <DetailSection title="外部リンク">
                            <dl className="space-y-4 text-sm">
                                <div>
                                    <dt className="mb-1 font-medium text-gray-500">
                                        公式サイト
                                    </dt>

                                    <dd>
                                        <DetailExternalLink url={hotel.website_url} />
                                    </dd>
                                </div>

                                <div>
                                    <dt className="mb-1 font-medium text-gray-500">
                                        予約サイト
                                    </dt>

                                    <dd>
                                        <DetailExternalLink url={hotel.reservation_url} />
                                    </dd>
                                </div>
                            </dl>
                        </DetailSection>

                        {/* FAQ */}
                        <DetailSection title="FAQ">
                            {hotel.hotel_faqs.length === 0 ? (
                                <p className="text-sm text-gray-500">
                                    FAQは登録されていません。
                                </p>
                            ) : (
                                <div className="space-y-4">
                                    {hotel.hotel_faqs.map((faq) => (
                                        <div
                                            key={faq.id}
                                            className="rounded-lg border
                                                    border-gray-200 p-4">

                                            <h3 className="mb-2 whitespace-pre-wrap
                                                        break-words font-medium
                                                        text-green-800">
                                                Q. {faq.question}
                                            </h3>

                                            <p className="whitespace-pre-wrap
                                                        break-words text-sm text-gray-700">
                                                A. {faq.answer}
                                            </p>
                                        </div>
                                    ))}
                                </div>
                            )}
                        </DetailSection>
                    </div>
                )}


                {/* 宿一覧へ戻る */}
                <div className="mt-8 text-center">
                    <Link
                        to="/admin/hotels"
                        className="inline-flex rounded-lg border
                                   border-green-700 bg-white px-6 py-3
                                   font-medium text-green-700
                                   hover:bg-green-50">
                        宿一覧へ戻る
                    </Link>
                </div>
            </main>

            {/* 宿削除確認モーダル */}
            {hotel !== null && (
                <HotelDeleteDialog
                    isOpen={isDeleteDialogOpen}
                    hotelId={hotel.id}
                    hotelName={hotel.name}
                    isDeleting={isDeleting}
                    errorMessage={deleteErrorMessage}
                    onClose={handleCloseDeleteDialog}
                    onDelete={handleDeleteHotel}
                    onCheckStatus={handleCheckDeleteStatus}
                />
            )}
        </div>
    )
}

export default HotelDetailPage
