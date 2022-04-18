class AddPartnerOffersData < ActiveRecord::Migration[6.1]
  def change
    body = <<-EOF
    Tally is an automated debt manager that helps pay down your balances.

    - Helps you automate your debt paydown
    - Tally only makes money if they can save you money
    - You'll need a minimum FICO score of 660 to be approved for a paydown loan
    EOF

    PartnerOffer.create!(
      active: true,
      title: 'DEBT MANAGEMENT',
      description: 'Get help paying down your debt',
      body: body,
      cta_copy: 'Overcome debt today',
      cta_url: 'https://zeta.life/tally',
      position: 1,
      image_url: 'https://d142whjg6dsdg2.cloudfront.net/partnerOffers/credit.png'
    )

    body = <<-EOF
    Lemonade offers tech-powered home, renters and pet insurance.

    - Get insurance in minutes, not days
    - Settle claims instantly without brokers or paperwork
    - Unclaimed premiums goes to a charity of your choice
    EOF

    PartnerOffer.create!(
      active: true,
      title: 'RENTERS/HOME INSURANCE',
      description: 'Home insurance made easy',
      body: body,
      cta_copy: 'Get a quote',
      cta_url: 'https://zeta.life/lemonade',
      position: 2,
      image_url: 'https://d142whjg6dsdg2.cloudfront.net/partnerOffers/insurance.png'
    )

    body = <<-EOF
    Bestow offers you affordable and easy life insurance starting at $5/month.

    - An online application with a decision in 10 minutes
    - Flexible term policies for up to $1 million
    - Customers aged 21-54 are eligible
    EOF

    PartnerOffer.create!(
      active: true,
      title: 'LIFE INSURANCE',
      description: 'Easy life insurance in minutes',
      body: body,
      cta_copy: 'Get covered',
      cta_url: 'https://zeta.life/bestow',
      position: 3,
      image_url: 'https://d142whjg6dsdg2.cloudfront.net/partnerOffers/insurance.png'
    )

    body = <<-EOF
    Lemonade offers tech-powered home, renters and pet insurance.

    - Get insurance in minutes, not days
    - Settle claims instantly without brokers or paperwork
    - Unclaimed premiums goes to a charity of your choice
    EOF

    PartnerOffer.create!(
      active: true,
      title: 'RENTERS/HOME INSURANCE',
      description: 'Home insurance made easy',
      body: body,
      cta_copy: 'Get a quote',
      cta_url: 'https://zeta.life/lemonade',
      position: 4,
      image_url: 'https://d142whjg6dsdg2.cloudfront.net/partnerOffers/insurance.png'
    )

    body = <<-EOF
    Trust & Will offers a customerized, affordable, and legally valid estate plan in 10 minutes.

    - More affordable than working 1:1 with a lawyer
    - Digital first
    - Offers wills, trusts and guardianships
    EOF

    PartnerOffer.create!(
      active: true,
      title: 'ESTATE PLANNING',
      description: 'Setup a will with confidence',
      body: body,
      cta_copy: 'Start Now',
      cta_url: 'https://zeta.life/trust&will',
      position: 5,
      image_url: 'https://d142whjg6dsdg2.cloudfront.net/partnerOffers/estate.png'
    )

    body = <<-EOF
    Join Public.com and start investing in the stock market with as little as $1.

    - Discover investments based on what you care about
    - Invest in fractional shares
    - Access a community of investors
    EOF

    PartnerOffer.create!(
      active: true,
      title: 'INVESTING',
      description: 'Invest like a pro',
      body: body,
      cta_copy: 'Install Now',
      cta_url: 'https://zeta.life/publicinvest',
      position: 6,
      image_url: 'https://d142whjg6dsdg2.cloudfront.net/partnerOffers/investing.png'
    )

    body = <<-EOF
    Capitalize makes it easy to roll up your retirement accounts.

    - Don't lose track of your money. 
    - Choose a new retirement account
    - They handle the paperwork, for free.
    EOF

    PartnerOffer.create!(
      active: true,
      title: '401k ROLLOVER',
      description: 'The easiest way to roll over your old 401k',
      body: body,
      cta_copy: 'Start Now',
      cta_url: 'https://zeta.life/capitalize',
      position: 7,
      image_url: 'https://d142whjg6dsdg2.cloudfront.net/partnerOffers/retirement.png'
    )

    body = <<-EOF
    Olive helps drivers access extended coverage and protection beyond basic insurance.

    - They focus on breakdowns not accidents
    - No monhtly pricing increases
    - Cancel anytime
    EOF

    PartnerOffer.create!(
      active: true,
      title: 'CAR INSURANCE',
      description: 'Get insurance for car repairs',
      body: body,
      cta_copy: 'Get covered',
      cta_url: 'https://zeta.life/olive',
      position: 8,
      image_url: 'https://d142whjg6dsdg2.cloudfront.net/partnerOffers/insurance.png'
    )

    body = <<-EOF
    Your credit scores should be free. And now they are. 

    - Check your scores anytime, anywhere, for free. 
    - Save smart with Credit Karma.
    EOF

    PartnerOffer.create!(
      active: true,
      title: 'CREDIT BUILDING',
      description: 'Build your credit score for free',
      body: body,
      cta_copy: 'Get started',
      cta_url: 'https://zeta.life/creditkarma',
      position: 9,
      image_url: 'https://d142whjg6dsdg2.cloudfront.net/partnerOffers/credit.png'
    )

    body = <<-EOF
    1Password manages your passwords for you.

    - Reduces the stress of remembering and coordinating passwords
    - Supports families of all sizes starting at $5/month
    - Available via web and mobile for easy access
    EOF

    PartnerOffer.create!(
      active: true,
      title: 'PASSWORD MANAGER',
      description: 'Go ahead, forget your passwords',
      body: body,
      cta_copy: 'Get 30 days free',
      cta_url: 'https://zeta.life/1password',
      position: 10,
      image_url: 'https://d142whjg6dsdg2.cloudfront.net/partnerOffers/tools.png'
    )
  end
end
