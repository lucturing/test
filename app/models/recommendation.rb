class Recommendation
  attr_reader :recommendations
  @recommendations = []

  def self.need_dd_tier
    {
      title: 'Get paid 2 days early!',
      body: 'Tap here to add Direct Deposit to Zeta.',
      cta_location: 'direct_deposit',
      img_url: 'some_cloudfront_link_i_am_a_placeholder_string',
      background_color: '#B0E6F2',
      position: 1
    }
  end

  def self.stay_in_sync
    {
      title: 'Want to stay in sync?',
      body:
        'Tap here to turn on push notifications to stay up-to-date on your account.',
      cta_location: 'settings',
      img_url: 'some_cloudfront_link_i_am_a_placeholder_string',
      background_color: '#B0E6F2',
      position: 2
    }
  end

  def self.get_help
    {
      title: 'Need a little help?',
      body: 'Tap here to schedule a 1:1 session with your Concierge',
      cta_location: 'new_message',
      img_url: 'some_cloudfront_link_i_am_a_placeholder_string',
      background_color: '#B0E6F2',
      position: 3
    }
  end

  def self.savings_challenge
    {
      title: 'Start a savings challenge!',
      body: 'Tap here to schedule a 1:1 session with your Concierge',
      cta_location: 'new_message',
      img_url: 'some_cloudfront_link_i_am_a_placeholder_string',
      background_color: '#B0E6F2',
      position: 4
    }
  end

  def self.print_recommendations
    @recommendations
  end

  def self.populate_default_recommendations
    @recommendations.push(stay_in_sync, savings_challenge)
  end

  def self.all_for_team(team:)
    @recommendations.push(need_dd_tier) unless team.has_dd_tier?
    @recommendations.push(get_help) unless team.has_scheduled_concierge_session?

    populate_default_recommendations
  end
end
