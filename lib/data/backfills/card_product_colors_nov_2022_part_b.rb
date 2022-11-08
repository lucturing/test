# do not run this until after the mobile logos have been updated to have dynamic color choices.

existing_virtual =
  CardProduct.find_by(external_id: 'cdpt_11gja3w0cxgphx') ||
    CardProduct.find_by(external_id: 'cdpt_11ghafjv2xr2bc')

existing_virtual.update(
  primary_color: '3EB579',
  secondary_color: '0D342D',
  eligible_joint: true,
  eligible_individual: false,
  default: false,
  internal_name: 'Original Joint Virtual Card',
  bank_client: 'fbo',
  modality: 'virtual',
  icon_top_color: '0D342D',
  icon_bottom_color: 'FFFFFF'
)
