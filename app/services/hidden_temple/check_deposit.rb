module HiddenTemple
  class CheckDeposit < Base
    attr_reader :check_deposit

    def initialize(check_deposit:)
      @check_deposit = check_deposit
    end

    def retrieve
      JSON.parse(client.get(resource: "/checks/#{check_deposit.tp_id}").body)[
        'check'
      ]
    end

    def create(params:)
      if online?
        client.post(
          resource: 'checks',
          data: params.merge(external_id: check_deposit.tp_id)
        )
      else
        true
      end
    end
  end
end
