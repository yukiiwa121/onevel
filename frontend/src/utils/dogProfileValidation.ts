import type {
    DogProfileFormData,
    DogProfileFormErrors,
} from '../types/dogProfile'

import type { DogBreed } from '../types/master'
import { calculateDogAge } from './dogAge'

export const MAX_DOG_NAME_LENGTH = 50
export const MAX_DOG_MEMO_LENGTH = 1000
export const MAX_DOG_WEIGHT = 999.99

// 愛犬プロフィールの入力チェック
export function validateDogProfile(
    data: DogProfileFormData,
    dogBreeds: DogBreed[],
): DogProfileFormErrors {
    const errors: DogProfileFormErrors = {}

    // 名前
    const name = data.name.trim()

    if (!name) {
        errors.name = '愛犬の名前を入力してください'
    } else if (
        Array.from(name).length > MAX_DOG_NAME_LENGTH
    ) {
        errors.name =
            `名前は${MAX_DOG_NAME_LENGTH}文字以内で入力してください`
    }

    // 犬種
    const dogBreedId = Number(data.dog_breed_id)

    if (!data.dog_breed_id) {
        errors.dog_breed_id = '犬種を選択してください'
    } else if (
        !Number.isSafeInteger(dogBreedId) ||
        dogBreedId <= 0 ||
        !dogBreeds.some(
            (breed) => breed.id === dogBreedId,
        )
    ) {
        errors.dog_breed_id =
            '有効な犬種を選択してください'
    }

    // 性別
    if (
        data.gender !== '' &&
        data.gender !== 'male' &&
        data.gender !== 'female'
    ) {
        errors.gender = '有効な性別を選択してください'
    }

    // 生年月日
    if (!data.birthday) {
        errors.birthday = '生年月日を入力してください'
    } else if (
        calculateDogAge(data.birthday) === '日付エラー'
    ) {
        errors.birthday =
            '未来の日付ではない有効な生年月日を入力してください'
    }

    // 体重
    const weight = data.weight.trim()

    if (weight !== '') {
        const numericWeight = Number(weight)

        if (
            !Number.isFinite(numericWeight) ||
            numericWeight <= 0 ||
            numericWeight > MAX_DOG_WEIGHT
        ) {
            errors.weight =
                `体重は0より大きく${MAX_DOG_WEIGHT}kg以下で入力してください`
        } else if (
            !/^\d+(?:\.\d{1,2})?$/.test(weight)
        ) {
            errors.weight =
                '体重は小数第2位までで入力してください'
        }
    }

    // 旅行メモ
    if (
        Array.from(data.travel_memo).length >
        MAX_DOG_MEMO_LENGTH
    ) {
        errors.travel_memo =
            `旅行メモは${MAX_DOG_MEMO_LENGTH}文字以内で入力してください`
    }

    // 旅行時の注意事項
    if (
        Array.from(data.travel_notes).length >
        MAX_DOG_MEMO_LENGTH
    ) {
        errors.travel_notes =
            `旅行時の注意事項は${MAX_DOG_MEMO_LENGTH}文字以内で入力してください`
    }

    // 写真変更と削除の同時指定を防止
    if (data.photo !== null && data.remove_photo) {
        errors.photo =
            '写真の変更と削除は同時に指定できません'
    }

    return errors
}