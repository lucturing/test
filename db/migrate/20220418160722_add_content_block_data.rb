class AddContentBlockData < ActiveRecord::Migration[6.1]
  def change
    body = <<-EOF
    ##Zeta's Advertiser Disclosure & Disclaimer

    Hi! Zeta is constantly looking for new ways to help you live a more healthy financial life. In doing so, we parter with other businesses and are paid to offer their services on our web and mobile platforms. Before sharing these partners on our platforms, we do research to select partners and offers that we think would help you most based on your demographic and financial profile.

    Many of these companies pay us to share their offers in this section meaning we might receive a fee when you demonstrate interest in a partner's service, sigh up for or purchase a partner's services, or whenever the partner earns revenue by providing its services to you. This compensation might factor into how, where and what order products appear on Zeta. It's also worth noting that the offers on our platform don't represent all competitors for that category (eg. car insurance).

    Please also note that the privacy policy of the owners of these third-party websites may differ from our own privacy policies. Please review these policies and security practices displayed on these third-party sites before providing any personal information. As a result, we cannot accept any liability for any failure of these external websites.

    If you ever have questions about these offers, send us a note at support@askzeta.com.
    EOF

    ContentBlock.create(
      key: 'partner_offers_disclosure',
      content_type: 'markdown',
      content: body
    )
  end
end
