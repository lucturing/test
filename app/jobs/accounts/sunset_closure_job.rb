module Accounts
  class SunsetClosureJob < ActiveJob::Base
    queue_as :low

    EXCLUDE_IDS = [
      7627,
      16_005,
      1392,
      17_479,
      8223,
      12_645,
      8431,
      8210,
      11_062,
      1048,
      7530,
      7540,
      1345,
      8325,
      9747,
      8210,
      17_360,
      1255,
      10_995,
      7284,
      7090,
      15_214,
      1266,
      11_443,
      1317,
      17_760,
      1422,
      8686,
      5407,
      1043,
      4837,
      11_556,
      16_302,
      3162,
      1598,
      14_014,
      11_417,
      1184,
      1108,
      1598,
      8274,
      10_504,
      10_509,
      12_642,
      6066,
      1694,
      8285,
      1251,
      14_648,
      15_127,
      1347,
      1178,
      1222,
      1479,
      2724,
      6101,
      16_794,
      11_171,
      17_052,
      8266,
      7799,
      11_578,
      8285,
      2337,
      1050,
      1114,
      12_642
    ]

    def perform(id: nil)
      return false unless id
      return false if id.to_i.in?(EXCLUDE_IDS)

      account = Account.find_by(id:)
      return if account.blank?

      system_admin = Admin.system_account
      if account.last_available_balance > 0
        account.update(sunset_at: Time.current, sunset_method: 'check')
      end

      Accounts::Closer
        .new(account:, by: system_admin)
        .mark_pending_closure(
          closure_reason: 'sunset',
          initiated_by: 'sunset'
        )
    end
  end
end
