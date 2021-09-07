module Vault
  module Interfaces
    module Treasury
      class CardEvent < Base
        RESOURCE = '/card_event'
        PAGE_SIZE = 100

        # to date is non-inclusive. if you provide 12/31 it only includes <= 12/30
        # if you leave it null, it defaults to today in UTC as the to date.
        def get(account_id:, from:, to: 1.day.from_now)
          resource = "#{RESOURCE}?id=#{account_id}"

          url =
            "#{resource}?page_size=#{PAGE_SIZE}&from_date=#{
              from.strftime('%Y-%m-%d')
            }"
          url += "&to_date=#{to.strftime('%Y-%m-%d')}" if to

          response = client.get(resource: url)
          card_events = []
          if response.data&.data && response.data.data != []
            (card_events << response.data.data).flatten!
          end
          while response.data&.page_next.present?
            url = response.data.page_next.split('treasuryprime.com')[1]
            response = client.get(resource: url)
            if response.data&.data && response.data.data != []
              (card_events << response.data.data).flatten!
            end
          end
          card_events
        end
      end
    end
  end
end

{
  'message_type' => 'auth-request',
  'amount' => '17.89',
  'bank_id' => 'bank_treasuryprime',
  'org_id' => 'org_zeta_fbo',
  'updated_at' => '2021-09-01T20:21:11Z',
  'currency' => 'USD',
  'status' => 'approved',
  'id' => 'cnm_11gjzr5qd4tkne',
  'card_id' => 'card_11gjjt8jd08vc5',
  'trace_id' => 'd594a5ba-165b-4c3f-b1cb-d6559b0c78e8',
  'network' => 'mastercard',
  'merchant' => {
    'name' => 'AMAZON.COM AMZN.COM/BI',
    'mcc' => '5942',
    'mid' => '372181910889',
    'address' => {
      'city' => nil,
      'state' => nil,
      'postal_code' => nil,
      'country' => nil
    }
  },
  'processor' => 'marqeta',
  'created_at' => '2021-09-01T20:21:11Z'
}
