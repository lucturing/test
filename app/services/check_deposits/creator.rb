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
                :obj

    def initialize(
      front_image:,
      back_image:,
      to_id:,
      to_type:,
      amount_in_cents:,
      memo: '',
      os_name:,
      os_version:
    )
      @front_image = front_image
      @back_image = back_image
      @to_id = to_id
      @to_type = to_type
      @amount_in_cents = amount_in_cents
      @memo = memo
      @os_name = os_name
      @os_version = os_version
      @errors = []
    end

    def handle_front_image
      up = SecureFiles::CheckImageUploader.new(file: front_image).process
      if up.dig(:response, :status) != 200
        @errors << { front_image: 'encounted an error while uploading' }
      end

      tp =
        Treasury::File.new.create(
          params: {
            content_hash: Digest::SHA1.digest(File.read(front_image.tempfile)),
            content_length: File.size(front_image.tempfile),
            content_type: front_image.content_type
          }
        )
      if !tp.data['id'].present?
        @errors << { front_image: 'encounted an error while uploading' }
      end
    end

    def handle_back_image
      up = SecureFiles::CheckImageUploader.new(file: back_image).process
      if up.dig(:response, :status) != 200
        @errors << { back_image: 'encounted an error while uploading' }
      end

      tp =
        Treasury::File.new.create(
          params: {
            content_hash: Digest::SHA1.digest(File.read(back_image.tempfile)),
            content_length: File.size(back_image.tempfile),
            content_type: back_image.content_type
          }
        )
      if !tp.data['id'].present?
        @errors << { back_image: 'encounted an error while uploading' }
      end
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
      handle_front_image
      return if errors.present?
      handle_back_image
      return if errors.present?
    end
  end
end
