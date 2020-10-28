module CheckDeposits
  class Creator
    attr_reader :front_image,
                :back_image,
                :to_id,
                :to_type,
                :amount_in_cents,
                :memo,
                :os_name,
                :os_version,
                :errors,
                :user,
                :obj

    def initialize(
      front_image:,
      back_image:,
      to_id:,
      to_type:,
      amount_in_cents:,
      memo: '',
      os_name:,
      os_version:,
      user:
    )
      @front_image = front_image
      @back_image = back_image
      @to_id = to_id
      @to_type = to_type
      @amount_in_cents = amount_in_cents
      @memo = memo
      @os_name = os_name
      @os_version = os_version
      @user = user
      @errors = []
      build
    end

    def build
      @obj =
        CheckDeposit.new(
          amount_in_cents: amount_in_cents,
          memo: memo,
          to: to_obj,
          creator: user,
          os_name: os_name,
          os_version: os_version
        )
    end

    def process
      unless to_obj
        @errors << { to_id: 'does not belong to this user' }
        return
      end
      handle_front_image
      return if errors.present?
      handle_back_image
      return if errors.present?

      if obj.save && obj.persisted?
        resp = obj.deposit
        if resp.data['id']
          obj.update(
            tp_id: resp.data['id'],
            tp_status: resp.data['status'],
            submitted_at: Time.now.utc
          )
          ActivityEvent.create(
            user: user,
            event: Activity::CheckDeposits::PartnerSubmitted::EVENT,
            meta: { id: obj.id }
          )
        else
          obj.update(submitted_at: Time.now.utc, tp_error: resp.data['error'])
          @errors << { submittal: resp.data['error'] }
        end
      else
        obj.errors.messages.map { |k, vals| @errors << { k.to_s => vals[0] } }
      end
    end

    def to_obj
      @to_obj ||=
        if to_type == 'Account'
          user.accounts.last
        elsif to_type == 'Goal'
          user.goals.find_by(id: to_id)&.primary_account
        else
          nil
        end
    end

    def secure_front_uploader
      @secure_front_uploader ||=
        SecureFiles::CheckImageUploader.new(file: front_image)
    end

    def secure_back_uploader
      @secure_front_uploader ||=
        SecureFiles::CheckImageUploader.new(file: back_image)
    end

    def treasury_front_upload
      @treasury_front_upload ||=
        Treasury::File.new.create(
          params: {
            content_hash: Digest::SHA1.digest(File.read(front_image.tempfile)),
            content_length: File.size(front_image.tempfile),
            content_type: front_image.content_type
          }
        )
    end

    def treasury_back_upload
      @treasury_back_upload ||=
        Treasury::File.new.create(
          params: {
            content_hash: Digest::SHA1.digest(File.read(back_image.tempfile)),
            content_length: File.size(back_image.tempfile),
            content_type: back_image.content_type
          }
        )
    end

    def handle_front_image
      secure_result = secure_front_uploader.process
      if secure_result.dig(:response, :status) != 200
        @errors <<
          {
            front_image:
              'encountered an error while uploading for secure storage'
          }
        return
      else
        @obj.front_image_file_name = secure_front_uploader.file_name
      end

      if !treasury_front_upload.data['id'].present?
        @errors <<
          { front_image: 'encountered an error while uploading for submission' }
      else
        @obj.front_tp_file_id = treasury_front_upload.data['id']
      end
    end

    def handle_back_image
      secure_result = secure_back_uploader.process
      if secure_result.dig(:response, :status) != 200
        @errors <<
          {
            back_image:
              'encountered an error while uploading for secure storage'
          }
        return
      else
        @obj.back_image_file_name = secure_back_uploader.file_name
      end

      if !treasury_back_upload.data['id'].present?
        @errors <<
          { back_image: 'encountered an error while uploading for submission' }
      else
        @obj.back_tp_file_id = treasury_back_upload.data['id']
      end
    end
  end
end
