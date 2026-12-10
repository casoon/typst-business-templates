#import "@local/business-templates:0.7.1": invoice

#invoice(
  data: json("invoice.json"),
  company: json("/data/company.json"),
)
