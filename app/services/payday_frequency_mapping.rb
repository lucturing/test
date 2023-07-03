class PaydayFrequencyMapping
  class << self
    # when going paycheck frequency -> bill frequency, you get a multiplier for how many
    # bills occur within the paycheck.
    # when going bill freq -> paycheck freq, you get a multipler for how many paychecks
    # occur in the bill frequency.
    def mapping
      @denominator_mapping ||=
        {
          weekly: {
            weekly: 1,
            every_other_week: 2,
            semi_monthly: 2,
            monthly: 4,
            every_other_month: 8,
            quarterly: 13,
            semi_yearly: 26,
            yearly: 52
          }.stringify_keys,
          every_other_week: {
            weekly: 0.5,
            every_other_week: 1,
            semi_monthly: 2,
            monthly: 2,
            every_other_month: 4,
            quarterly: 6,
            semi_yearly: 13,
            yearly: 26
          }.stringify_keys,
          semi_monthly: {
            weekly: 0.4,
            every_other_week: 0.67,
            semi_monthly: 1,
            monthly: 2,
            every_other_month: 4,
            quarterly: 6,
            semi_yearly: 12,
            yearly: 24
          }.stringify_keys,
          monthly: {
            weekly: 0.2,
            every_other_week: 0.33,
            semi_monthly: 0.5,
            monthly: 1,
            every_other_month: 2,
            quarterly: 3,
            semi_yearly: 6,
            yearly: 12
          }.stringify_keys
        }.stringify_keys
    end
  end
end
