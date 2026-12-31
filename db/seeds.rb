 # This file should ensure the existence of records required to run the application in every environment (production,
 # development, test). The code here should be idempotent so that it can be executed at any point in every environment.
 # The data can then be loaded with the bin/rails db:seed command (or created alongside the database with db:setup).
 #
 # Example:
 #
 #   ["Action", "Comedy", "Drama", "Horror"].each do |genre_name|
 #     MovieGenre.find_or_create_by!(name: genre_name)
 #   end

 # 都道府県マスターデータ
 prefectures = {
    hokkaido: %w[
        北海道
        ],
    tohoku: %w[
        青森県 岩手県 宮城県 秋田県 山形県 福島県
        ],
    kanto: %w[
        群馬県 栃木県 茨城県 埼玉県 千葉県 東京都 神奈川県
        ],
    chubu: %w[
        新潟県 富山県 石川県 福井県 山梨県 長野県 岐阜県 静岡県 愛知県
        ],
    kinki: %w[
        三重県 滋賀県 京都府 大阪府 兵庫県 奈良県 和歌山県
        ],
    chugoku: %w[
        鳥取県 島根県 岡山県 広島県 山口県
        ],
    shikoku: %w[
        徳島県 香川県 愛媛県 高知県
        ],
    kyusyu_okinawa: %w[
        福岡県 佐賀県 長崎県 熊本県 大分県 宮崎県 鹿児島県 沖縄県
        ]
    }

    prefectures.each do |region, names|
        names.each do |name|
            prefecture = Prefecture.find_or_initialize_by(name: name)
            prefecture.update!(region: region)
        end
    end

    puts "都道府県マスターデータ: #{Prefecture.count}件"

 # 体験カテゴリーマスターデータ
 experiences = [
    { name: "ドッグラン・アジリティ", slug: "dog-run" },
    { name: "森林散策・ウォーキング", slug: "walking" },
    { name: "プール・水遊び", slug: "water" },
    { name: "食事・記念日グルメ", slug: "dining" },
    { name: "観光地巡り", slug: "sightseeing" }
 ]

 experiences.each do |data|
    experience = Experience.find_or_initialize_by(slug: data[:slug])
    experience.update!(name: data[:name])
 end

 puts "体験カテゴリーマスターデータ: #{Experience.count}件"

 # 犬種マスターデータ
 dog_breeds = {
small: %w[
    チワワ
    トイプードル
    ミニチュアプードル
    ポメラニアン
    ミニチュアダックスフンド
    カニンヘンダックスフンド
    ミニチュアシュナウザー
    ヨークシャーテリア
    マルチーズ
    シーズー
    ビションフリーゼ
    パピヨン
    パグ
    ペキニーズ
    キャバリアキングチャールズスパニエル
    イタリアングレーハウンド
    ジャックラッセルテリア
    ミニチュアピンシャー
    ウエストハイランドホワイトテリア
    狆
    ノーフォークテリア
    ノーリッチテリア
    ボロニーズ
    ブリュッセルグリフォン
    ベルジアングリフォン
    プチブラバンソン
    チャイニーズクレステッドドッグ
    トイマンチェスターテリア
    ケアーンテリア
    スキッパーキ
    ハバニーズ
    日本テリア
    レークランドテリア
    チベタンスパニエル
    ボーダーテリア
    ラサアプソ
    プラシュスキークリサジーク
    ダンディディンモントテリア
    アーフェンピンシャー
    コトンドテュレアール
    ランカシャーヒーラー
    シーリハムテリア
    ミックス犬(小型犬：10kg未満)
    ],

    medium: %w[
    柴犬
    フレンチブルドッグ
    ボストンテリア
    ビーグル
    ウェルシュコーギーペンブローク
    ウェルシュコーギーカーディガン
    ボーダーコリー
    シェットランドシープドッグ
    アメリカンコッカースパニエル
    イングリッシュコッカースパニエル
    イングリッシュスプリンガースパニエル
    日本スピッツ
    ミディアムプードル
    ウィペット
    ミニチュアブルテリア
    スコティッシュテリア
    スタンダードダックスフンド
    コーイケルホンディエ
    ワイアーフォックステリア
    ウェルシュテリア
    バセンジー
    ミニチュアアメリカンシェパード
    四国犬
    北海道犬
    甲斐犬
    紀州犬
    ジャーマンピンシャー
    ロマーニャウォータードッグ
    ブリタニースパニエル
    スタッフォードシャーブルテリア
    ベドリントンテリア
    アイリッシュソフトコーテッドウィートンテリア
    キースホンド
    プチバセットグリフォンバンデーン
    ケリーブルーテリア
    オーストラリアンキャトルドッグ
    アイリッシュテリア
    ポリッシュローランドシープドッグ
    ジャーマンハンティングテリア
    チベタンテリア
    ミックス犬(中型犬：10kg以上20kg未満)
    ],

    large: %w[
    ゴールデンレトリバー
    ラブラドールレトリバー
    スタンダードプードル
    シベリアンハスキー
    ジャーマンシェパード
    ダルメシアン
    ドーベルマン
    秋田犬
    サモエド
    フラットコーテッドレトリバー
    アイリッシュセター
    ワイマラナー
    ボルゾイ
    オールドイングリッシュシープドッグ
    ロットワイラー
    アラスカンマラミュート
    オーストラリアンシェパード
    チャウチャウ
    ホワイトスイスシェパードドッグ
    ラフコリー
    ボクサー
    アフガンハウンド
    ポーチュギーズウォータードッグ
    サルーキ
    ベルジアンシェパードドッグマリノア
    ベルジアンシェパードドッグタービュレン
    エアデールテリア
    ノヴァスコシアダックトーリングレトリーバー
    イングリッシュセター
    ブルドッグ
    バセットハウンド
    シャーペイ
    ジャイアントシュナウザー
    チェコスロバキアンウルフドッグ
    ショートヘアードハンガリアンビズラ
    ミックス犬(大型犬：20kg以上40kg未満)
    ],

    giant: %w[
    グレートデーン
    セントバーナード
    グレートピレニーズ
    ニューファンドランド
    バーニーズマウンテンドッグ
    アイリッシュウルフハウンド
    レオンベルガー
    マスティフ
    セントラルアジアシェパードドッグ
    プレサカナリオ
    ミックス犬(超大型犬：40kg以上)
    ]
}
dog_breeds.each do |size, names|
    names.each do |name|
        dog_breed = DogBreed.find_or_initialize_by(name: name)
        dog_breed.update!(size: size)
    end
end

puts "犬種マスターデータ: #{DogBreed.count}件"

# スポットカテゴリーマスターデータ
spot_categories = [
    {
        name: "動物病院",
        slug: "animal_hospital",
        icon: "hospital",
        color: "#dc4545"
    },
    {
        name: "飲食店",
        slug: "restaurant",
        icon: "utensils",
        color: "#d97706"
    },
    {
        name: "カフェ",
        slug: "cafe",
        icon: "coffee",
        color: "#93633d"
    },
    {
        name: "ドッグラン",
        slug: "dog_run",
        icon: "dog",
        color: "#43836a"
    },
    {
        name: "公園・散策スポット",
        slug: "park",
        icon: "trees",
        color: "#43836a"
    },
    {
        name: "水遊びスポット",
        slug: "water_activity",
        icon: "waves",
        color: "#3186c5"
    },
    {
        name: "観光施設",
        slug: "sightseeing",
        icon: "camera",
        color: "#8b65bc"
    },
    {
        name: "ペットショップ",
        slug: "pet_shop",
        icon: "shopping-bag",
        color: "#be7298"
    },
    {
        name: "コンビニ・スーパー",
        slug: "grocery_store",
        icon: "store",
        color: "#64748b"
    },
    {
        name: "トリミングサロン",
        slug: "grooming_salon",
        icon: "scissors",
        color: "#8b65bc"
    },
    {
        name: "その他",
        slug: "other",
        icon: "map-pin",
        color: "#64748b"
    }
]

spot_categories.each_with_index do |data, index|
    spot_category = SpotCategory.find_or_initialize_by(
        slug: data[:slug]
    )

    spot_category.update!(
        name: data[:name],
        icon: data[:icon],
        color: data[:color],
        sort_order: index + 1
    )
end

puts "スポットカテゴリーマスターデータ: #{SpotCategory.count}件"
