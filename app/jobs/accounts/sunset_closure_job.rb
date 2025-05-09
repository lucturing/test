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
      11_586,
      15_936,
      12_660,
      17_650,
      9273,
      8210,
      17_360,
      1255,
      8259,
      10_995,
      7284,
      7090,
      15_214,
      1266,
      11_443,
      9359,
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
      17_063,
      15_617,
      12_265,
      18_340,
      1274,
      8341,
      2440,
      2337,
      1050,
      16_168,
      3095,
      16_664,
      9677,
      17_649,
      11_589,
      7592,
      6263,
      1295,
      9151,
      15_747,
      16_605,
      7117,
      14_656,
      14_304,
      1408,
      8285,
      12_746,
      15_278,
      18_313,
      4116,
      8264,
      1114,
      8572,
      8265,
      14_616,
      18_133,
      9108,
      2595,
      9751,
      1885,
      17_838,
      3057,
      10_042,
      1121,
      1187,
      10_390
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
