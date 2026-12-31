module Api
    module V1
        module Admin
            class SpotsController < BaseController
                MAX_BIGINT_ID = 9_223_372_036_854_775_807

                def index
                    spots = Spot.includes(:prefecture, :spot_category)
                                .order(updated_at: :desc, id: :desc)

                    if params[:keyword].present?
                        keyword = ActiveRecord::Base.sanitize_sql_like(
                            params[:keyword].to_s.strip
                        )

                        spots = spots.where(
                            "spots.name ILIKE ?", "%#{keyword}%"
                        )
                    end

                    case params[:published]
                    when "true"
                        spots = spots.published
                    when "false"
                        spots = spots.unpublished
                    end

                    page = [ params[:page].to_s.to_i, 1 ].max
                    spots = spots.page(page).per(20)

                    render json: {
                        spots: spots.map do |spot|
                            spot_summary_json(spot)
                        end,
                        pagination: {
                            current_page: spots.current_page,
                            per_page: spots.limit_value,
                            total_count: spots.total_count,
                            total_pages: spots.total_pages
                        }
                    }, status: :ok
                end

                def show
                    spot = Spot.find(params[:id])

                    render json: {
                        spot: spot_detail_json(spot)
                    }, status: :ok

                rescue ActiveRecord::RecordNotFound
                    render_not_found
                end

                def create
                    spot = Spot.new(spot_params)
                    spot.save!

                    render json: {
                        message: "スポットを登録しました",
                        spot: spot_detail_json(spot)
                    }, status: :created

                rescue ActiveRecord::RecordInvalid => e
                    render_validation_errors(
                        e.record,
                        "スポットの登録に失敗しました"
                    )
                end

                def update
                    spot = Spot.find(params[:id])
                    attributes = spot_params(partial: true)

                    spot.with_lock do
                        spot.update!(attributes)
                    end

                    render json: {
                        message: "スポット情報を更新しました",
                        spot: spot_detail_json(spot)
                    }, status: :ok

                rescue ActiveRecord::RecordNotFound
                    render_not_found

                rescue ActiveRecord::RecordInvalid => e
                    render_validation_errors(
                        e.record,
                        "スポット情報の更新に失敗しました"
                    )
                end

                def destroy
                    spot = Spot.find(params[:id])

                    spot.with_lock do
                        spot.destroy!
                    end

                    render json: {
                        message: "スポットを削除しました"
                    }, status: :ok

                rescue ActiveRecord::RecordNotFound
                    render_not_found

                rescue ActiveRecord::RecordNotDestroyed
                    render json: {
                        error: "スポットの削除に失敗しました"
                    }, status: :unprocessable_content
                end

                private

                def spot_summary_json(spot)
                    {
                        id: spot.id,
                        name: spot.name,
                        prefecture_name: spot.prefecture.name,
                        spot_category: spot.spot_category.as_json(
                            only: %i[id name icon color]
                        ),
                        published: spot.published,
                        updated_at: spot.updated_at
                    }
                end

                def spot_detail_json(spot)
                    spot.as_json(
                        only: %i[
                            id
                            name
                            prefecture_id
                            experience_id
                            spot_category_id
                            address
                            latitude
                            longitude
                            description
                            website_url
                            published
                        ]
                    )
                end

                def spot_params(partial: false)
                    payload = params.require(:spot)

                    unless payload.is_a?(ActionController::Parameters)
                        raise ActionController::BadRequest,
                            "スポット情報の送信形式が正しくありません"
                    end

                    payload.each_pair do |key, value|
                        if value.is_a?(Array) ||
                            value.is_a?(ActionController::Parameters)

                            raise ActionController::BadRequest,
                                "spot.#{key}の送信形式が正しくありません"
                        end
                    end

                    %i[prefecture_id spot_category_id].each do |attribute|
                        if !partial || payload.key?(attribute)
                            validate_id_param!(payload, attribute)
                        end
                    end

                    if payload.key?(:experience_id)
                        validate_id_param!(
                            payload,
                            :experience_id,
                            allow_blank: true
                        )
                    end

                    if payload.key?(:published) &&
                        ![ true, false, "true", "false" ].include?(payload[:published])

                        raise ActionController::BadRequest,
                            "公開状態はtrueまたはfalseで指定してください"
                    end

                    payload.permit(
                        :name,
                        :prefecture_id,
                        :experience_id,
                        :spot_category_id,
                        :address,
                        :latitude,
                        :longitude,
                        :description,
                        :website_url,
                        :published
                    )
                end

                def validate_id_param!(payload, attribute, allow_blank: false)
                    value = payload[attribute]

                    return if allow_blank && (value.nil? || value == "")

                    valid = case value
                    when Integer
                        value.between?(1, MAX_BIGINT_ID)
                    when String
                        value.match?(/\A[1-9][0-9]{0,18}\z/) &&
                            value.to_i <= MAX_BIGINT_ID
                    else
                        false
                    end

                    return if valid

                    raise ActionController::BadRequest,
                        "spot.#{attribute}は正の整数で指定してください"
                end

                def render_not_found
                    render json: {
                        error: "スポットが見つかりませんでした"
                    }, status: :not_found
                end

                def render_validation_errors(record, message)
                    render json: {
                        error: message,
                        errors: record.errors.map do |error|
                            {
                                field: "spot.#{error.attribute}",
                                message: error.message
                            }
                        end
                    }, status: :unprocessable_content
                end
            end
        end
    end
end
