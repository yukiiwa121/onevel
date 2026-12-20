import type { Prefecture, Region,} from '../../../types/master'
import type { HotelFormData, HotelFormErrors, } from '../../../types/hotel'
import FieldError from './FieldError'

type BasicInfoField =
    | 'name'
    | 'prefecture_id'
    | 'address'
    | 'description'
    | 'phone'
    | 'latitude'
    | 'longitude'
    | 'website_url'
    | 'reservation_url'

type BasicInfoSectionProps = {
    formData: HotelFormData
    prefectures: Prefecture[]
    onChange: (
        field: BasicInfoField,
        value: string,
    ) => void
    errors: HotelFormErrors
}

// 地方名
const REGION_LABELS: Record<Region, string> = {
    hokkaido: '北海道',
    tohoku: '東北',
    kanto: '関東',
    chubu: '中部',
    kinki: '近畿',
    chugoku: '中国',
    shikoku: '四国',
    kyusyu_okinawa: '九州・沖縄',
}

const REGION_ORDER: Region[] = [
    'hokkaido',
    'tohoku',
    'kanto',
    'chubu',
    'kinki',
    'chugoku',
    'shikoku',
    'kyusyu_okinawa',
]

const inputClassName =
    'w-full rounded-lg border border-gray-300 ' +
    'bg-white px-4 py-3 text-gray-800 ' +
    'focus:border-green-600 focus:outline-none ' +
    'focus:ring-1 focus:ring-green-600'

const labelClassName =
    'mb-2 block text-sm font-medium text-gray-700'

function BasicInfoSection({
    formData,
    prefectures,
    onChange,
    errors,
}: BasicInfoSectionProps) {

    function hasError(field: BasicInfoField): boolean {
        return (errors[`hotel.${field}`]?.length ?? 0) > 0
    }

    function getInputClassName(
        field: BasicInfoField,
    ): string {
        if (hasError(field)) {
            return (
                'w-full rounded-lg border border-red-500 ' +
                'bg-white px-4 py-3 text-gray-800 ' +
                'focus:border-red-600 focus:outline-none ' +
                'focus:ring-1 focus:ring-red-600'
            )
        }

        return inputClassName
    }
    return (
        <section
            aria-labelledby="basic-info-heading"
            className="rounded-xl bg-white p-6 shadow-sm">

            <h2
                id="basic-info-heading"
                className="mb-6 border-b border-gray-200
                           pb-4 text-xl font-bold text-green-800">
                基本情報
            </h2>

            <div className="space-y-6">

                {/* 宿名 */}
                <div>
                    <label
                        htmlFor="hotel-name"
                        className={labelClassName}>
                        宿名
                        <span className="ml-2 text-xs text-red-600">
                            必須
                        </span>
                    </label>

                    <input
                        id="hotel-name"
                        type="text"
                        value={formData.name}
                        onChange={(event) =>
                            onChange('name', event.target.value)
                        }
                        className={getInputClassName('name')}
                        aria-invalid={hasError('name')}
                        aria-describedby={
                            hasError('name')
                            ? 'hotel-name-error'
                            : undefined
                        }
                        placeholder="宿泊施設の名前を入力"
                        required
                    />

                    <FieldError
                        id="hotel-name-error"
                        messages={errors['hotel.name']} />
                </div>

                {/* 都道府県 */}
                <div>
                    <label
                        htmlFor="hotel-prefecture"
                        className={labelClassName}>
                        都道府県
                        <span className="ml-2 text-xs text-red-600">
                            必須
                        </span>
                    </label>

                    <select
                        id="hotel-prefecture"
                        required
                        value={formData.prefecture_id}
                        onChange={(event) =>
                            onChange(
                                'prefecture_id',
                                event.target.value,
                            )
                        }
                        className={getInputClassName('prefecture_id')}
                        aria-invalid={hasError('prefecture_id')}
                        aria-describedby={
                            hasError('prefecture_id')
                                ? 'hotel-prefecture-error'
                                : undefined
                        }>

                        <option value="">
                            都道府県を選択してください
                        </option>

                        {REGION_ORDER.map((region) => {
                            const regionPrefectures =
                                prefectures.filter(
                                    (prefecture) =>
                                        prefecture.region === region,
                                )

                            if (regionPrefectures.length === 0) {
                                return null
                            }

                            return (
                                <optgroup
                                    key={region}
                                    label={REGION_LABELS[region]}>

                                    {regionPrefectures.map(
                                        (prefecture) => (
                                            <option
                                                key={prefecture.id}
                                                value={prefecture.id}>
                                                {prefecture.name}
                                            </option>
                                        ),
                                    )}

                                </optgroup>
                            )
                        })}

                    </select>
                    <FieldError
                        id="hotel-prefecture-error"
                        messages={errors['hotel.prefecture_id']} />
                </div>

                {/* 住所 */}
                <div>
                    <label
                        htmlFor="hotel-address"
                        className={labelClassName}>
                        住所
                        <span className="ml-2 text-xs text-red-600">
                            必須
                        </span>
                    </label>

                    <input
                        id="hotel-address"
                        type="text"
                        required
                        value={formData.address}
                        onChange={(event) =>
                            onChange('address', event.target.value)
                        }
                        placeholder="市区町村・番地・建物名"
                        className={getInputClassName('address')}
                        aria-invalid={hasError('address')}
                        aria-describedby={
                            hasError('address')
                                ? 'hotel-address-error'
                                : undefined
                        }
                    />
                    <FieldError
                        id="hotel-address-error"
                        messages={errors['hotel.address']}/>
                </div>

                {/* 宿の紹介文 */}
                <div>
                    <label
                        htmlFor="hotel-description"
                        className={labelClassName}>
                        宿の紹介文
                    </label>

                    <textarea
                        id="hotel-description"
                        rows={5}
                        value={formData.description}
                        onChange={(event) =>
                            onChange(
                                'description',
                                event.target.value,
                            )
                        }
                        placeholder="宿の特徴や魅力を入力してください"
                        className={inputClassName}
                    />
                </div>

                {/* 電話番号 */}
                <div>
                    <label
                        htmlFor="hotel-phone"
                        className={labelClassName}>
                        電話番号
                    </label>

                    <input
                        id="hotel-phone"
                        type="tel"
                        value={formData.phone}
                        onChange={(event) =>
                            onChange('phone', event.target.value)
                        }
                        placeholder="047-000-0000"
                        className={inputClassName}
                    />
                </div>

                {/* 緯度・経度 */}
                <div>
                    <div className="grid grid-cols-1 gap-4
                                    sm:grid-cols-2">

                        <div>
                            <label
                                htmlFor="hotel-latitude"
                                className={labelClassName}>
                                緯度
                            </label>

                            <input
                                id="hotel-latitude"
                                type="text"
                                inputMode="decimal"
                                value={formData.latitude}
                                onChange={(event) =>
                                    onChange(
                                        'latitude',
                                        event.target.value,
                                    )
                                }
                                placeholder="35.1234567"
                                className={getInputClassName('latitude')}
                                aria-invalid={hasError('latitude')}
                                aria-describedby={
                                    hasError('latitude')
                                        ? 'hotel-latitude-error'
                                        : undefined
                                }
                            />
                            <FieldError
                                id="hotel-latitude-error"
                                messages={errors['hotel.latitude']} />
                        </div>

                        <div>
                            <label
                                htmlFor="hotel-longitude"
                                className={labelClassName}>
                                経度
                            </label>

                            <input
                                id="hotel-longitude"
                                type="text"
                                inputMode="decimal"
                                value={formData.longitude}
                                onChange={(event) =>
                                    onChange(
                                        'longitude',
                                        event.target.value,
                                    )
                                }
                                placeholder="139.1234567"
                                className={getInputClassName('longitude')}
                                aria-invalid={hasError('longitude')}
                                aria-describedby={
                                    hasError('longitude')
                                        ? 'hotel-longitude-error'
                                        : undefined
                                }
                            />
                            <FieldError
                                id="hotel-longitude-error"
                                messages={errors['hotel.longitude']}/>
                        </div>

                    </div>

                    <p className="mt-2 text-xs text-gray-500">
                        地図表示などに使用する位置情報です。
                        未入力でも登録できます。
                    </p>
                </div>

                {/* 公式サイトURL */}
                <div>
                    <label
                        htmlFor="hotel-website-url"
                        className={labelClassName}>
                        公式サイトURL
                    </label>

                    <input
                        id="hotel-website-url"
                        type="url"
                        value={formData.website_url}
                        onChange={(event) =>
                            onChange(
                                'website_url',
                                event.target.value,
                            )
                        }
                        placeholder="https://example.com"
                        className={getInputClassName('website_url')}
                        aria-invalid={hasError('website_url')}
                        aria-describedby={
                            hasError('website_url')
                                ? 'hotel-website-url-error'
                                : undefined
                        }
                    />
                    <FieldError
                        id="hotel-website-url-error"
                        messages={errors['hotel.website_url']}/>
                </div>

                {/* 予約サイトURL */}
                <div>
                    <label
                        htmlFor="hotel-reservation-url"
                        className={labelClassName}>
                        予約サイトURL
                    </label>

                    <input
                        id="hotel-reservation-url"
                        type="url"
                        value={formData.reservation_url}
                        onChange={(event) =>
                            onChange(
                                'reservation_url',
                                event.target.value,
                            )
                        }
                        placeholder="https://example.com/reservation"
                        className={getInputClassName('reservation_url')}
                        aria-invalid={hasError('reservation_url')}
                        aria-describedby={
                            hasError('reservation_url')
                                ? 'hotel-reservation-url-error'
                                : undefined
                        }
                    />
                    <FieldError
                        id="hotel-reservation-url-error"
                        messages={errors['hotel.reservation_url']}/>
                </div>

            </div>
        </section>
    )
}

export default BasicInfoSection