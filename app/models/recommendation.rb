class Recommendation
  RECOMMENDATIONS = [
    {
      id: SecureRandom.hex,
      title: 'Get paid 2 days early!',
      body: 'Tap here to add Direct Deposit to Zeta.',
      cta_location: 'direct_deposit',
      img_url: 'some_cloudfront_link_i_am_a_placeholder_string',
      background_color: '#B0E6F2',
      position: 1
    },
    {
      id: SecureRandom.hex,
      title: 'Want to stay in sync?',
      body:
        'Tap here to turn on push notifications to stay up-to-date on your account.',
      cta_location: 'settings',
      img_url: 'some_cloudfront_link_i_am_a_placeholder_string',
      background_color: '#B0E6F2',
      position: 2
    },
    {
      id: SecureRandom.hex,
      title: 'Need a little help?',
      body: 'Tap here to schedule a 1:1 session with your Concierge',
      cta_location: 'new_message',
      img_url: 'some_cloudfront_link_i_am_a_placeholder_string',
      background_color: '#B0E6F2',
      position: 3
    },
    {
      id: SecureRandom.hex,
      title: 'Start a savings challenge!',
      body: 'Tap here to schedule a 1:1 session with your Concierge',
      cta_location: 'new_message',
      img_url: 'some_cloudfront_link_i_am_a_placeholder_string',
      background_color: '#B0E6F2',
      position: 4
    }
  ]

  def self.all
    RECOMMENDATIONS
  end

  def self.all_for_team(team:)
    # if the primary account on team has dd tier flag set to true, return
    # the recommendations array without 'get paid 2 days early'
  end
end
