import { useState } from 'react'
import type { ChangeEvent } from 'react'
import type {
    HotelImageFormData,
    ExistingHotelImageFormData,
    HotelImageItem,
} from '../../../types/hotel'
import type { Experience } from '../../../types/master'
import {
    MAX_HOTEL_IMAGES,
    IMAGE_ACCEPT,
    validateHotelImage,
} from '../../../utils/hotelImageValidation'
import HotelImageCard from './HotelImageCard'

type HotelImageSectionProps = {
    images: HotelImageFormData[]
    existingImages: ExistingHotelImageFormData[]
    experiences: Experience[]
    onChange: (images: HotelImageItem[]) => void
    isValidating: boolean
    onValidatingChange: (isValidating: boolean) => void
}
// 既存画像・新規画像の表示順を1から振り直す
function normalizeSortOrder(
    images: HotelImageItem[],
): HotelImageItem[] {
    return images.map((image, index) => ({
        ...image,
        sort_order: index + 1,
    }))
}

function HotelImageSection({
    images: newImages,
    existingImages,
    experiences,
    onChange,
    isValidating,
    onValidatingChange,
}: HotelImageSectionProps) {
    const [errorMessages, setErrorMessages] =
        useState<string[]>([])
    // 登録済み画像と新規画像を統合
    const images: HotelImageItem[] = [
        ...existingImages.map((image) => ({
            ...image,
            kind: 'existing' as const,
            client_id: `existing-${image.id}`,
        })),
        ...newImages.map((image) => ({
            ...image,
            kind: 'new' as const,
        })),
    ].sort((a, b) => a.sort_order - b.sort_order)

    // 画像ファイルの追加
    async function handleFileChange(
        event: ChangeEvent<HTMLInputElement>,
    ) {
        const files = Array.from(
            event.target.files ?? [],
        )

        // 同じファイルを再選択できるようにする
        event.target.value = ''

        if (files.length === 0 || isValidating) {
            return
        }

        setErrorMessages([])

        if (images.length + files.length > MAX_HOTEL_IMAGES) {
            setErrorMessages([
                `画像は最大${MAX_HOTEL_IMAGES}枚まで登録できます`,
            ])
            return
        }

        onValidatingChange(true)

        try {
            const errors: string[] = []
            const validFiles: File[] = []

            for (const file of files) {
                const error = await validateHotelImage(file)

                if (error) {
                    errors.push(`${file.name}：${error}`)
                } else {
                    validFiles.push(file)
                }
            }
            const addedImages: HotelImageItem[] =
                validFiles.map((file, index) => ({
                    kind: 'new',
                    client_id: crypto.randomUUID(),
                    image: file,
                    experience_id: '',
                    caption: '',
                    sort_order: images.length + index + 1,
                    is_primary:
                        images.length === 0 && index === 0,
                }))
                if (addedImages.length > 0) {
                    onChange(
                        normalizeSortOrder([
                            ...images,
                            ...addedImages,
                        ]),
                    )
                }
            setErrorMessages(errors)

        } catch {
            setErrorMessages([
                '画像の確認中にエラーが発生しました',
            ])
        } finally {
            onValidatingChange(false)
        }
    }

    // 画像の説明文・カテゴリーを更新
    function updateImage(
        clientId: string,
        changes: Partial<
            Pick<
                HotelImageItem,
                'experience_id' | 'caption'
            >
        >,
    ) {
        onChange(
            images.map((image) =>
                image.client_id === clientId
                    ? { ...image, ...changes }
                    : image,
            ),
        )
    }

    // メイン画像の設定
    function updatePrimary(
        clientId: string,
        checked: boolean,
    ) {
        onChange(
            images.map((image) => ({
                ...image,
                is_primary: checked
                    ? image.client_id === clientId
                    : image.client_id === clientId
                        ? false
                        : image.is_primary,
            })),
        )
    }

    // 画像の削除
    function removeImage(clientId: string) {
        const remainingImages = images.filter(
            (image) => image.client_id !== clientId,
        )

        onChange(
            normalizeSortOrder(remainingImages),
        )
    }

    // 画像の表示順を変更
    function moveImage(
        clientId: string,
        direction: -1 | 1,
    ) {
        const currentIndex = images.findIndex(
            (image) => image.client_id === clientId,
        )

        if (currentIndex === -1) return

        const nextIndex = currentIndex + direction

        if (
            nextIndex < 0 ||
            nextIndex >= images.length
        ) {
            return
        }

        const reorderedImages = [...images]

        const currentImage =
            reorderedImages[currentIndex]

        reorderedImages[currentIndex] =
            reorderedImages[nextIndex]

        reorderedImages[nextIndex] =
            currentImage

        onChange(
            normalizeSortOrder(reorderedImages),
        )
    }

    return (
        <section
            id="hotel-image-section"
            tabIndex={-1}
            aria-labelledby="hotel-image-heading"
            className="rounded-xl bg-white p-6 shadow-sm">

            <h2
                id="hotel-image-heading"
                className="mb-4 border-b border-gray-200
                           pb-4 text-xl font-bold text-green-800">
                宿画像
            </h2>

            <p className="mb-2 text-sm text-gray-600">
                宿の魅力や体験が伝わる画像を登録してください。
            </p>

            <p className="mb-4 text-xs text-gray-500">
                JPEG・PNG・WebP形式 /
                1枚5MBまで /
                最大{MAX_HOTEL_IMAGES}枚
            </p>

            {/* ファイル選択 */}
            <div className="mb-4">

                <label
                    htmlFor="hotel-image-files"
                    className="mb-2 block text-sm
                               font-medium text-gray-700">
                    画像ファイルを選択
                </label>

                <input
                    id="hotel-image-files"
                    type="file"
                    multiple
                    accept={IMAGE_ACCEPT}
                    disabled={
                        isValidating ||
                        images.length >= MAX_HOTEL_IMAGES
                    }
                    onChange={handleFileChange}
                    className="w-full rounded-lg border
                               border-gray-300 p-3
                               text-sm text-gray-600
                               file:mr-4 file:rounded-md
                               file:border-0
                               file:bg-green-100
                               file:px-4 file:py-2
                               file:font-medium
                               file:text-green-800
                               disabled:cursor-not-allowed
                               disabled:opacity-50"
                />

            </div>

            {/* 画像検証中 */}
            {isValidating && (
                <p
                    role="status"
                    className="mb-4 text-sm text-green-700">
                    画像ファイルを確認しています...
                </p>
            )}

            {/* エラーメッセージ */}
            {errorMessages.length > 0 && (
                <div
                    role="alert"
                    className="mb-4 rounded-lg border
                               border-red-200 bg-red-50 p-4">

                    <ul className="list-disc space-y-1
                                   pl-5 text-sm text-red-700">

                        {errorMessages.map((message, index) => (
                            <li key={index}>
                                {message}
                            </li>
                        ))}

                    </ul>
                </div>
            )}

            {/* 登録枚数 */}
            <div className="mb-4 flex items-center
                            justify-between gap-2">

                <span className="text-sm text-gray-500">
                    登録画像
                </span>

                <span
                    aria-live="polite"
                    className="text-sm font-medium
                               text-green-700">
                    {images.length} / {MAX_HOTEL_IMAGES}枚
                </span>

            </div>

            {images.length === 0 && (
                <p className="rounded-lg bg-gray-50 p-4
                              text-center text-sm text-gray-500">
                    画像はまだ登録されていません。
                </p>
            )}

            {/* 画像一覧 */}
            <fieldset
                disabled={isValidating}
                className="grid grid-cols-1 gap-4
                           sm:grid-cols-2">

                {images.map((image, index) => (
                    <HotelImageCard
                        key={image.client_id}
                        hotelImage={image}
                        experiences={experiences}
                        index={index}
                        totalImages={images.length}
                        onChange={updateImage}
                        onPrimaryChange={updatePrimary}
                        onRemove={removeImage}
                        onMove={moveImage}
                    />
                ))}

            </fieldset>

        </section>
    )
}

export default HotelImageSection