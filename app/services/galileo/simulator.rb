module Galileo
  class Simulator < Base
    attr_reader :account, :pan, :auth_ids

    def initialize(account:)
      @account = account
      @pan = account.decrypted_account_number(
        decrypter: Admin.system_account,
        reason: 'simulating transactions'
      )
      @auth_ids = []
    end

    def process
      15.times do
        @auth_ids << create_transaction({
          "accountNo" => pan,
          'amount' => ('%.2f' % rand(5.00..500.00)).to_f,
          'association' => 'visa',
          'merchantName' => Faker::Company.name
        })
      end
    end

    def create_transaction(params)
      request_log = GalileoApiLog.create(source: account).reload
      response = client.post(
        resource: 'createSimulatedCardSettle',
        data: params.merge(
          'transactionId' => request_log.transaction_id
        )
      )

      response
    end
  end
end