module CheckDeposits
  class Resubmitter
    attr_reader :check_deposit, :creator

    def initialize(check_deposit:)
      @check_deposit = check_deposit
    end

    def reprocess
      @creator =
        CheckDeposits::Creator.new(
          front_image_asset: {
            key: check_deposit.front_image_file_name,
            type: 'image/jpeg'
          },
          back_image_asset: {
            key: check_deposit.back_image_file_name,
            type: 'image/jpeg'
          },
          to_id: check_deposit.to_id,
          to_type: check_deposit.to_type,
          amount_in_cents: check_deposit.amount_in_cents,
          memo: check_deposit.memo,
          os_name: check_deposit.os_name,
          os_version: check_deposit.os_version,
          user: check_deposit.creator
        )
      if creator.process
        creator
      else
        raise Exception.new("could not reprocess Check ##{check_deposit.id}")
      end
    end
  end
end
