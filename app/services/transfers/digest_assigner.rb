module Transfers
  class DigestAssigner
    attr_reader :transfer

    def initialize(transfer:)
      @transfer = transfer
    end

    def process
      return false if transfer.provider == Transfer::ZETA_BOOK_KEY
      if transfer.service == Transfer::ON_DEMAND_SERVICE && !transfer.astra?
        return false
      end
      unless transfer.status.in?(%w[pending sent]) && transfer.processed_at
        return false
      end
      if transfer.context == PaySomeone::Query::CONTEXT
        transfer.add_to_payment_digest
      else
        return false unless transfer_digest
        return false if transfer.process_now && !transfer.astra?

        transfer_digest.update(
          obj_ids: (transfer_digest.obj_ids + [transfer.id]).uniq
        )
      end
    end

    def digest_params
      @digest_params ||=
        { process_date: transfer.processed_at.to_date, user: transfer.creator }
    end

    def transfer_digest
      @transfer_digest ||=
        begin
          TransferDigest.find_or_create_by(digest_params)
        rescue ActiveRecord::RecordNotUnique
          TransferDigest.find_by(digest_params)
        end
    end
  end
end
