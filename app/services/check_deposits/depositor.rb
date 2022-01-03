module CheckDeposits
  class Depositor
    attr_reader :check_deposit

    delegate :id,
             :vault_client,
             :tp_id,
             :account,
             :amount_in_cents,
             :back_tp_file_id,
             :front_tp_file_id,
             :os_name,
             :os_version,
             :creator,
             to: :check_deposit

    def initialize(check_deposit:)
      @check_deposit = check_deposit
    end

    def process
      if tp_id.present?
        raise Exception.new("#{self.class} ##{id} has already been submitted")
      end
      vault_client.check_deposit_api.create(params: deposit_params)
    end

    def deposit_params
      {
        account_id: account.tp_id,
        amount: '%.2f' % (amount_in_cents.to_f / 100),
        back_image_file_id: back_tp_file_id,
        front_image_file_id: front_tp_file_id,
        device: {
          os_name: os_name,
          os_version: os_version
        },
        person_id: creator.owner_id_for_account(account)
      }
    end
  end
end
