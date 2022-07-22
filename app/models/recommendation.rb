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
    }
  ]

  def self.all
    RECOMMENDATIONS
  end
end
