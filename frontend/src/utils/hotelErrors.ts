import type {
    HotelFieldError,
    HotelFormErrors,
} from '../types/hotel'

// Rails APIのエラーをフォーム用の形式に変換
export function convertHotelApiErrors(
    fieldErrors: HotelFieldError[],
): HotelFormErrors {
    const errors: HotelFormErrors =
        Object.create(null)

    fieldErrors.forEach(({ field, message }) => {
        const fieldKey = field.trim()

        if (message.trim() === '') {
            return
        }

        const key = fieldKey || 'hotel.base'

        if (!errors[key]) {
            errors[key] = []
        }

        if (!errors[key].includes(message)) {
            errors[key].push(message)
        }
    })

    return errors
}

// フロントエンドとRails APIのエラーを統合
export function mergeHotelFormErrors(
    validationErrors: HotelFormErrors,
    serverErrors: HotelFormErrors,
): HotelFormErrors {
    const mergedErrors: HotelFormErrors =
        Object.create(null)

    const errorSources = [
        validationErrors,
        serverErrors,
    ]

    errorSources.forEach((source) => {
        Object.entries(source).forEach(
            ([field, messages]) => {
                if (!mergedErrors[field]) {
                    mergedErrors[field] = []
                }

                messages.forEach((message) => {
                    if (
                        !mergedErrors[field].includes(message)
                    ) {
                        mergedErrors[field].push(message)
                    }
                })
            },
        )
    })

    return mergedErrors
}

// 指定された項目のエラーを解除
export function clearHotelFormErrors(
    errors: HotelFormErrors,
    fields: string[],
): HotelFormErrors {
    const fieldsToClear = new Set(fields)

    const remainingErrors: HotelFormErrors =
        Object.create(null)

    Object.entries(errors).forEach(
        ([field, messages]) => {
            if (!fieldsToClear.has(field)) {
                remainingErrors[field] = [...messages]
            }
        },
    )

    return remainingErrors
}

// 配列項目の変更・削除・並び替えに伴う
// APIエラーの解除とインデックス更新
export function remapHotelArrayErrors<T extends object>(
    errors: HotelFormErrors,
    arrayField: string,
    previousItems: T[],
    nextItems: T[],
    getItemId: (item: T) => string,
): HotelFormErrors {
    const remainingErrors: HotelFormErrors =
        Object.create(null)

    const prefix = `${arrayField}.`

    Object.entries(errors).forEach(
        ([field, messages]) => {
            // 対象配列以外のエラーは維持
            if (!field.startsWith(prefix)) {
                remainingErrors[field] = [...messages]
                return
            }

            const fieldPath = field.slice(prefix.length)

            const match = /^(\d+)\.(.+)$/.exec(fieldPath)

            // インデックスを持たないエラーは維持
            if (!match) {
                remainingErrors[field] = [...messages]
                return
            }

            const oldIndex = Number(match[1])
            const itemField = match[2]

            const previousItem = previousItems[oldIndex]

            // 対応する項目が不明なエラーは維持
            if (!previousItem) {
                remainingErrors[field] = [...messages]
                return
            }

            const itemId = getItemId(previousItem)

            const newIndex = nextItems.findIndex(
                (item) => getItemId(item) === itemId,
            )

            // 削除された項目のエラーは解除
            if (newIndex === -1) {
                return
            }

            const nextItem = nextItems[newIndex]

            // 変更された入力項目のエラーは解除
            if (
                Object.prototype.hasOwnProperty.call(
                    previousItem,
                    itemField,
                ) &&
                Object.prototype.hasOwnProperty.call(
                    nextItem,
                    itemField,
                ) &&
                !Object.is(
                    previousItem[itemField as keyof T],
                    nextItem[itemField as keyof T],
                )
            ) {
                return
            }

            // 新しいインデックスにエラーを移動
            const newField =
                `${prefix}${newIndex}.${itemField}`

            const existingMessages =
                remainingErrors[newField] ?? []

            remainingErrors[newField] = [
                ...new Set([
                    ...existingMessages,
                    ...messages,
                ]),
            ]
        },
    )

    return remainingErrors
}