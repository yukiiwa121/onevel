module Api
  module V1
    class DogProfilesController < ApplicationController
      class PhotoUploadError < StandardError
      end
      before_action :set_cache_control
      before_action :require_member!
      before_action :set_dog_profile, only: [
        :show, :update, :destroy, :photo
      ]

      rescue_from ActiveRecord::RecordNotFound,
                  with: :render_not_found
      rescue_from ActiveRecord::RecordInvalid,
                  with: :render_record_invalid

      rescue_from PhotoUploadError,
                  with: :render_photo_upload_error

      def index
        authorize DogProfile

        dog_profiles = policy_scope(DogProfile)
          .includes(:dog_breed)
          .with_attached_photo
          .order(:id)

        render json: {
          dog_profiles: dog_profiles.map do |dog_profile|
            serialize_dog_profile(dog_profile)
          end
        }, status: :ok
      end

      def show
        authorize @dog_profile

        render json: {
          dog_profile: serialize_dog_profile(@dog_profile)
        }, status: :ok
      end

      def create
        uploaded_blobs = []

        attributes = dog_profile_params

        dog_profile = current_user.dog_profiles.build(
            attributes.except(:photo, :remove_photo)
        )

        authorize dog_profile

        remove_photo = remove_photo_requested?(attributes)

        validate_photo_operation!(
            dog_profile,
            attributes,
            remove_photo
        )

        if remove_photo
            invalid_photo!(
            dog_profile,
            "新規登録時に写真の削除は指定できません"
            )
        end

        current_user.with_lock do
            unless dog_profile.valid?
            raise ActiveRecord::RecordInvalid.new(dog_profile)
            end

            if attributes.key?(:photo)
            blob = prepare_photo!(
                dog_profile,
                attributes[:photo],
                uploaded_blobs
            )

            dog_profile.photo = blob
            end

            dog_profile.save!
        end

        render json: {
            message: "愛犬プロフィールを登録しました",
            dog_profile: serialize_dog_profile(dog_profile)
        }, status: :created
        ensure
        cleanup_uploaded_blobs(uploaded_blobs)
        end

        def update
            uploaded_blobs = []

            authorize @dog_profile

            attributes = dog_profile_params

            remove_photo = remove_photo_requested?(attributes)

            validate_photo_operation!(
                @dog_profile,
                attributes,
                remove_photo
            )

            @dog_profile.with_lock do
                @dog_profile.assign_attributes(
                attributes.except(:photo, :remove_photo)
                )

                if attributes.key?(:photo)
                blob = prepare_photo!(
                    @dog_profile,
                    attributes[:photo],
                    uploaded_blobs
                )

                @dog_profile.photo = blob
                elsif remove_photo
                @dog_profile.photo = nil
                end

                @dog_profile.save!
            end

            render json: {
                message: "愛犬プロフィールを更新しました",
                dog_profile: serialize_dog_profile(@dog_profile)
            }, status: :ok
            ensure
            cleanup_uploaded_blobs(uploaded_blobs)
        end

        def destroy
            authorize @dog_profile

            @dog_profile.destroy!

            render json: {
                message: "愛犬プロフィールを削除しました"
            }, status: :ok
        end

        def photo
            authorize @dog_profile

            unless @dog_profile.photo.attached?
                return render json: {
                error: "愛犬写真が見つかりません"
                }, status: :not_found
            end

            blob = @dog_profile.photo.blob

            response.headers["X-Content-Type-Options"] = "nosniff"

            send_data(
                blob.download,
                filename: blob.filename.to_s,
                type: blob.content_type,
                disposition: "inline"
            )
            rescue ActiveStorage::FileNotFoundError
            render json: {
                error: "愛犬写真が見つかりません"
            }, status: :not_found
        end

      private

      def set_cache_control
        response.headers["Cache-Control"] = "no-store"
      end

      def require_member!
        unless current_user
          return render json: {
            error: "ログインが必要です"
          }, status: :unauthorized
        end

        unless current_user.role_member?
          render json: {
            error: "この操作を行う権限がありません"
          }, status: :forbidden
        end
      end

      def set_dog_profile
        @dog_profile = policy_scope(DogProfile)
          .includes(:dog_breed)
          .with_attached_photo
          .find(params[:id])
      end

      def dog_profile_params
        payload = params[:dog_profile]

        unless payload.is_a?(ActionController::Parameters)
            raise ActionController::BadRequest,
                "愛犬プロフィールの送信形式が正しくありません"
        end

        permitted_attributes = [
            :name,
            :dog_breed_id,
            :gender,
            :birthday,
            :weight,
            :travel_memo,
            :travel_notes,
            :photo,
            :remove_photo
        ]

        permitted_attributes.each do |attribute|
            next unless payload.key?(attribute)

            value = payload[attribute]

            if value.is_a?(Array) ||
            value.is_a?(ActionController::Parameters)
            raise ActionController::BadRequest,
                    "#{attribute}の送信形式が正しくありません"
            end

            if attribute != :photo &&
            value.is_a?(ActionDispatch::Http::UploadedFile)
            raise ActionController::BadRequest,
                    "#{attribute}の送信形式が正しくありません"
            end
        end

        params.expect(
            dog_profile: permitted_attributes
        )
        end

      def serialize_dog_profile(dog_profile)
        {
          id: dog_profile.id,
          name: dog_profile.name,
          dog_breed_id: dog_profile.dog_breed_id,
          dog_breed: {
            id: dog_profile.dog_breed.id,
            name: dog_profile.dog_breed.name,
            size: dog_profile.dog_breed.size
          },
          gender: dog_profile.gender,
          birthday: dog_profile.birthday.iso8601,
          weight: dog_profile.weight&.to_f,
          travel_memo: dog_profile.travel_memo,
          travel_notes: dog_profile.travel_notes,
          photo_url: dog_profile.photo.attached? ?
            photo_api_v1_dog_profile_path(dog_profile) : nil
        }
      end

      def render_validation_errors(dog_profile)
        render json: {
          error: "愛犬プロフィールの保存に失敗しました",
          errors: dog_profile.errors.map do |error|
            {
              field: error.attribute.to_s,
              message: error.message
            }
          end
        }, status: :unprocessable_content
      end

      def render_not_found
        render json: {
          error: "愛犬プロフィールが見つかりません"
        }, status: :not_found
      end

      def remove_photo_requested?(attributes)
        return false unless attributes.key?(:remove_photo)

        case attributes[:remove_photo]
        when true, "true"
            true
        when false, "false"
            false
        else
            raise ActionController::BadRequest,
                "remove_photoはtrueまたはfalseで指定してください"
        end
        end

        def validate_photo_operation!(
        dog_profile,
        attributes,
        remove_photo
        )
        if attributes.key?(:photo) && remove_photo
            invalid_photo!(
            dog_profile,
            "写真の登録と削除を同時に指定することはできません"
            )
        end
        end

        def invalid_photo!(dog_profile, message)
        dog_profile.errors.add(:photo, message)

        raise ActiveRecord::RecordInvalid.new(dog_profile)
        end

        def validate_uploaded_photo!(dog_profile, uploaded_photo)
            unless uploaded_photo.is_a?(
                ActionDispatch::Http::UploadedFile
            )
                invalid_photo!(
                dog_profile,
                "画像ファイルを添付してください"
                )
            end

            if uploaded_photo.size > DogProfile::MAX_FILE_SIZE
                invalid_photo!(
                dog_profile,
                "ファイル容量は5MB以下にしてください"
                )
            end

            io = uploaded_photo.tempfile

            begin
            io.rewind

            detected_type = Marcel::MimeType.for(io)

            unless DogProfile::ALLOWED_CONTENT_TYPES.include?(
            detected_type
            )
            invalid_photo!(
                dog_profile,
                "JPEG・PNG・WebP形式で登録してください"
            )
            end

            io.rewind

            decoded_image = Vips::Image.new_from_buffer(
            io.read,
            "",
            access: :sequential,
            fail_on: :warning
            )

            if decoded_image.width * decoded_image.height >
            DogProfile::MAX_IMAGE_PIXELS
            invalid_photo!(
                dog_profile,
                "画像は4000万画素以下にしてください"
            )
            end

            decoded_image.avg

            detected_type
            rescue Vips::Error
                invalid_photo!(
                dog_profile,
                "正常な画像ファイルを添付してください"
                )
            ensure
            io.rewind
        end

        def prepare_photo!(
            dog_profile,
            uploaded_photo,
            uploaded_blobs
            )
            detected_type = validate_uploaded_photo!(
                dog_profile,
                uploaded_photo
            )

            io = uploaded_photo.tempfile

            begin
                io.rewind

                blob = ActiveStorage::Blob.create_after_unfurling!(
                io: io,
                filename: uploaded_photo.original_filename,
                content_type: detected_type
                )

                uploaded_blobs << blob

                io.rewind

                begin
                blob.upload_without_unfurling(io)
                rescue StandardError => e
                Rails.logger.error(
                    "[DogProfilePhotoUpload] " \
                    "blob_id=#{blob.id} " \
                    "error=#{e.class.name}"
                )

                raise PhotoUploadError,
                        "写真の保存に失敗しました。時間をおいて再度お試しください"
                end

                blob
            ensure
                io.rewind
            end
            end

            def cleanup_uploaded_blobs(uploaded_blobs)
                uploaded_blobs.reverse_each do |blob|
                    begin
                    next if blob.attachments.exists?

                    blob.delete

                    persisted_blob = ActiveStorage::Blob.find_by(
                        id: blob.id
                    )

                    persisted_blob&.destroy!
                    rescue StandardError => e
                    Rails.logger.error(
                        "[DogProfilePhotoCleanup] " \
                        "blob_id=#{blob.id} " \
                        "error=#{e.class.name}"
                    )
                    end
                end
            end

            def render_record_invalid(exception)
                render_validation_errors(exception.record)
                end

                def render_photo_upload_error(exception)
                render json: {
                    error: exception.message,
                    errors: [
                    {
                        field: "photo",
                        message: exception.message
                    }
                    ]
                }, status: :service_unavailable
            end
        end
    end
  end
end
