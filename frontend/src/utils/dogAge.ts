// 生年月日から愛犬の年齢を計算
export function calculateDogAge(
    birthday: string,
): string {
    // 日付形式の確認
    if (!/^\d{4}-\d{2}-\d{2}$/.test(birthday)) {
        return '日付エラー'
    }

    const [year, month, day] = birthday
        .split('-')
        .map(Number)

    const birthDate = new Date(year, month - 1, day)
    const today = new Date()

    // 存在しない日付の確認
    if (
        birthDate.getFullYear() !== year ||
        birthDate.getMonth() !== month - 1 ||
        birthDate.getDate() !== day
    ) {
        return '日付エラー'
    }

    // 未来の日付の確認
    if (birthDate > today) {
        return '日付エラー'
    }

    // 生年月日から経過月数を計算
    let totalMonths =
        (today.getFullYear() - year) * 12 +
        (today.getMonth() - (month - 1))

    // 当月の誕生日の日付に達していない場合
    if (today.getDate() < day) {
        totalMonths -= 1
    }

    const age = Math.floor(totalMonths / 12)
    const months = totalMonths % 12

    // 1歳未満の場合は月齢も表示
    if (age === 0 && months > 0) {
        return `0歳${months}か月`
    }

    return `${age}歳`
}