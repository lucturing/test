module Transfers
  class DigestAssigner
    attr_reader :transfer

    def initialize(transfer:)
      @transfer = transfer
    end

    def process
      return false if transfer.provider == Transfer::ZETA_BOOK_KEY
      unless transfer.status.in?(%w[pending sent]) && transfer.processed_at
        return false
      end
      return false unless digest && !transfer.process_now
      digest.update(obj_ids: (digest.obj_ids + [transfer.id]).uniq)
    end

    def digest_params
      @digest_params ||=
        { process_date: transfer.processed_at.to_date, user: transfer.creator }
    end

    def digest
      @transfer_digest ||=
        begin
          TransferDigest.find_by(digest_params) ||
            TransferDigest.create(digest_params)
        rescue ActiveRecord::RecordNotUnique
          TransferDigest.find_by(digest_params)
        end
    end
  end
end
