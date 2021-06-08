namespace :backfill do
  desc 'Backfills emoji field on goals based on a type mapping'
  task goal_emojis: :environment do
    mapping = {
      'general' => '💾',
      'emergency' => '🚨',
      'debt' => '💣',
      'wedding' => '💍',
      'home' => '🏡',
      'vacation' => '🌴',
      'family' => '🍼',
      'car' => '🚗',
      'college' => '🎓',
      'custom' => '💾'
    }
    Subaccount.find_each do |goal|
      goal.update!(emoji: mapping[goal.goal_type]) if goal.emoji.blank?
    end
  end
end
