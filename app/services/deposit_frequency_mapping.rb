class DepositFrequencyMapping
  class << self
    # when going deposit frequency -> bill frequency, you get a multiplier for how many
    # bills occur within the deposit.
    # when going bill freq -> deposit freq, you get a multipler for how many deposits
    # occur in the bill frequency.
    def mapping
      @denominator_mapping ||=
        {
          weekly: {
            weekly: 1,
            every_other_week: 2,
            semi_monthly: 2.1666,
            monthly: 4.3333,
            every_other_month: 8.6666,
            quarterly: 13,
            semi_yearly: 26,
            yearly: 52
          }.stringify_keys,
          every_other_week: {
            weekly: 0.5,
            every_other_week: 1,
            semi_monthly: 1, # was 1.0833
            monthly: 2, # was 2.1666
            every_other_month: 4, # was 4.3333
            quarterly: 6, # was 6.5
            semi_yearly: 12, # was 13
            yearly: 24 # was 26
          }.stringify_keys,
          semi_monthly: {
            weekly: 0.5, # was 0.4615
            every_other_week: 1, # was 0.9230
            semi_monthly: 1,
            monthly: 2,
            every_other_month: 4,
            quarterly: 6,
            semi_yearly: 12,
            yearly: 24
          }.stringify_keys,
          monthly: {
            weekly: 0.25, # was 0.2307
            every_other_week: 0.5, # was 0.4615
            semi_monthly: 0.5,
            monthly: 1,
            every_other_month: 2,
            quarterly: 3,
            semi_yearly: 6,
            yearly: 12
          }.stringify_keys,
          every_other_month: {
            weekly: 0.1153,
            every_other_week: 0.25, # was 0.2307
            semi_monthly: 0.25,
            monthly: 0.5,
            every_other_month: 1,
            quarterly: 1.5,
            semi_yearly: 3,
            yearly: 6
          }.stringify_keys,
          quarterly: {
            weekly: 0.0769,
            every_other_week: 0.1666, # was 0.1538
            semi_monthly: 0.1666,
            monthly: 0.3333,
            every_other_month: 0.6666,
            quarterly: 1,
            semi_yearly: 2,
            yearly: 4
          }.stringify_keys,
          semi_yearly: {
            weekly: 0.0384,
            every_other_week: 0.0833, # was 0.0769
            semi_monthly: 0.0833,
            monthly: 0.1666,
            every_other_month: 0.3333,
            quarterly: 0.5,
            semi_yearly: 1,
            yearly: 2
          }.stringify_keys,
          yearly: {
            weekly: 0.0192,
            every_other_week: 0.0416, # was 0.0384
            semi_monthly: 0.0416,
            monthly: 0.0833,
            every_other_month: 0.1666,
            quarterly: 0.25,
            semi_yearly: 0.5,
            yearly: 1
          }.stringify_keys
        }.stringify_keys
    end
  end
end
