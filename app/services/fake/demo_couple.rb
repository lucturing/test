module Fake
  class DemoCouple
    DEFAULT_PASSWORD = 'H0lyD1ver'

    def self.create(**args)
      # PFM Users
      pfm_user =
        PfmUser.find_by(email: args[:user_email]) ||
          PfmUser.create!(
            email: args[:user_email],
            password: args[:password] || DEFAULT_PASSWORD,
            first_name: args[:user_first_name] || 'User',
            last_name: args[:user_last_name] || 'Demo'
          )

      pfm_partner =
        PfmUser.find_by(email: args[:user_email]) ||
          PfmUser.create!(
            email: args[:partner_email],
            password: args[:password] || DEFAULT_PASSWORD,
            first_name: args[:partner_first_name] || 'Partner',
            last_name: args[:partner_last_name] || 'Demo'
          )

      # Local User Accounts
      if pfm_user.user
        raise Exception.new("#{pfm_user.email} already has a user account")
      end
      if pfm_partner.user
        raise Exception.new("#{pfm_partner.email} already has a user account")
      end
      user =
        User.create!(
          pfm_user: pfm_user,
          cohort_id: Cohort.first.id,
          demo: true,
          completed_onboarding_at: Time.now.utc,
          team_name: 'Demo',
          user_type: 'primary',
          tp_id: SecureRandom.hex,
          tp_person_id: SecureRandom.hex
        )
      partner =
        User.create!(
          pfm_user: pfm_partner,
          cohort_id: Cohort.first.id,
          demo: true,
          completed_onboarding_at: Time.now.utc,
          team_name: 'Demo',
          user_type: 'partner',
          tp_id: SecureRandom.hex,
          tp_person_id: SecureRandom.hex
        )

      # Profile info
      user.profile.update(
        date_of_birth: 30.years.ago,
        anniversary: 5.years.ago,
        street_address_1: '10 Something Rd',
        zipcode: 10_010,
        city: 'New York',
        state: 'New York',
        ssn_last_4: 1111
      )
      partner.profile.update(
        date_of_birth: 28.years.ago,
        anniversary: 5.years.ago,
        street_address_1: '10 Something Rd',
        zipcode: 10_010,
        city: 'New York',
        state: 'New York',
        ssn_last_4: 1112
      )
      Relationship.create_couple(user: user, partner: partner)

      account_app =
        AccountApplication.create!(
          user_ids: [user.id, partner.id],
          status: Vault::Interfaces::Treasury::Apply::APPROVED_STATUS,
          product: Vault::Interfaces::Treasury::Apply::PRODUCT,
          demo: true
        )

      account =
        Account.create!(
          account_application_id: account_app.id,
          last_available_balance: 0,
          last_current_balance: 0,
          last_balance_updates_at: Time.now.utc,
          mask: '1111',
          name: 'Demo Account',
          status: 'active',
          tp_id: SecureRandom.hex,
          demo: true
        )
      account.account_ownerships.create(user: user, account: account)
      account.account_ownerships.create(user: partner, account: account)
      Card.create!(
        activated_at: Time.now.utc,
        last_four: '1111',
        status: 'active',
        account_id: account.id,
        tp_id: SecureRandom.hex,
        user_id: user.id,
        demo: true
      )
      Card.create!(
        activated_at: Time.now.utc,
        last_four: '1111',
        status: 'active',
        account_id: account.id,
        tp_id: SecureRandom.hex,
        user_id: partner.id,
        demo: true
      )

      vendor_names = "Amazon,Venmo,iTunes,Starbucks,Mcdonald's,Apple".split(',')
      trans = []
      rand(3..10).times do
        vendor_name = vendor_names[rand(0..vendor_names.count)]
        amt = rand(100..60_000) * -1
        amt *= -1 if rand(0..4) == 1
        trans <<
          Tran.create(
            amount_in_cents: amt,
            occurred_at: Time.now.utc,
            name: vendor_name,
            fingerprint: SecureRandom.hex,
            description: vendor_name,
            tp_type: amt < 0 ? 'charge' : 'deposit',
            account: account
          )
      end

      Transactions::Processor.new(transactions: trans, account: account).process

      OpenStruct.new(user: user, partner: partner, account: account)
    end
  end
end
