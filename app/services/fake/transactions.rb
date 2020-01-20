module Fake
  class Transactions
    attr_accessor :account, :vendor_names, :months_to_generate, :index

    def initialize(account:, months_to_generate: 2)
      @account = account
      @months_to_generate = months_to_generate
      @vendor_names = Vendors.names.split(",")
      @index = Tran.count + 10
    end

    def run
      generate_authed
      generate_posted
    end

    def generate_authed
      rand(1..4).times do
        @index += 1
        vendor_name = vendor_names[rand(0..vendor_names.count)]
        amt = rand(100..35000)
        amt *= -1 if rand(0..4) == 1
        t = rand(0..18).hours.ago
        Tran.create(
          activity_type: 'DB',
          amount_in_cents: amt,
          authorized_at: t,
          name: vendor_name,
          account: account,
          gal_id: "DB-#{@index}"
        )
      end
    end

    def generate_posted
      t = Time.now.utc
      idx = 1

      while t > months_to_generate.months.ago do
        rand(1..3).times do
          @index += 1
          vendor_name = vendor_names[rand(0..vendor_names.count)]
          amt = rand(100..35000)
          amt *= -1 if rand(0..4) == 1
          Tran.create(
            activity_type: 'DB',
            amount_in_cents: amt,
            authorized_at: t,
            posted_at: t,
            name: vendor_name,
            account: account,
            gal_id: "DB-#{@index}"
          )
        end
        t -= 18.hours
      end
    end
  end
end