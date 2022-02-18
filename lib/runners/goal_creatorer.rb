mojis = %w[
  🔪
  💖
  🤘
  🍔
  🤯
  😤
  🤖
  🏌🏼‍♂️
  🏃‍♀️
  😿
  👩‍🦲
  👩🏼‍🎨
  🧍🏽‍♀️
  👩‍❤️‍💋‍👩
  👢
  👠
  👘
  🧶
  🩲
  👒
  👝
  🧤
  🎒
  🐺
  🐝
]

initial_goal = Goal.find(4207)

goals =
  80.times.map do |n|
    Goals::Creator.new(
      data: {
        nickname:
          "#{[Faker::Space.planet, Faker::Coffee.blend_name, Faker::Dessert.topping].sample} #{n}",
        emoji: mojis.sample,
        goal_type: initial_goal.purpose,
        account_id: initial_goal.account_id
      },
      user: initial_goal.creator
    ).create
  end
all_goals = [initial_goal, *goals]

initial_goal = Goal.find(4207)
gorls = initial_goal.account.goals
50.times do
  gorls.each_with_index do |goal, i|
    next_goal = gorls[i + 1] || gorls.first

    Transfers::Creator.new(
      data: {
        amount_in_cents: (00_1..00_5).to_a.sample,
        from_type: 'Goal',
        from_id: goal.id,
        to_type: 'Goal',
        to_id: next_goal.id,
        service: Transfer::DEFAULT_SERVICE,
        process_on: Date.current,
        process_now: true
      },
      user: initial_goal.creator
    ).create
  end
end
