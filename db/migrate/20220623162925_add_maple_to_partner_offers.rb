class AddMapleToPartnerOffers < ActiveRecord::Migration[6.1]
  def change
    body = <<-EOF
    Maple's free household management app keeps you organized & working together.
    
    - Organize household topics and family chat
    - Build a shared family calendar
    - Create shared to-do lists
        EOF
    
        PartnerOffer.create!(
          active: true,
          title: 'HOUSEHOLD TOOLS',
          description: 'Get your family organized',
          body: body,
          cta_copy: 'Start organizing',
          cta_url: 'https://zeta.life/maple',
          position: 10,
          image_url: 'https://d142whjg6dsdg2.cloudfront.net/partnerOffers/estate.png'
        )
  end
end
 