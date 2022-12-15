if !UserFeature.exists?(name: 'personal_account')
  UserFeature.create!(
    name: 'personal_account',
    description:
      'Allows a user to open an individual account via self-serve in the Zeta App'
  )
end

feature = UserFeature.find_by(name: 'personal_account')
user_ids = %w[
  40551
  40553
  43491
  49622
  42069
  43492
  37110
  38521
  41168
  43368
  49623
  42069
  42153
  31502
  49493
  49532
  43140
  43142
  43140
  43142
  50443
  50445
  50964
  50965
  49210
  49220
  570
  574
  51372
  51686
  1036
  1077
  50822
  50819
  49573
  49575
  49808
  49807
  51647
  51799
  8136
  50930
  53573
  53574
  55498
  55580
  50567
  50569
  53404
  54883
  54893
  54894
  30580
  30582
  49807
  49808
  40467
  57320
  57321
  58147
  58148
  1458
  40524
  40581
  58223
  59734
  58956
  51678
  40485
  49549
  50088
  43467
  43484
]

begin
  results =
    user_ids.map do |id|
      user = User.find(id)
      feature.enable_for(user: user)
      "#{id},#{feature.enabled_for?(user: user) ? 'Success' : 'Failure'}"
    rescue StandardError => e
      "#{id},#{e}"
    end

  puts 'User ID,Result'
  puts results.join("\n")
end
