# The sidebar sits outside the page navigator; transitions depend on the platform

On wide windows the sidebar stays open beside the page. It lives in `AppShell`, outside the page navigator, so a page change animates only the page. A sidebar inside each page moved with every transition. The page area is clipped and painted with the theme background, so transitions never draw over the sidebar or show the white web page.

Web and desktop use a fade-through transition; Android and iOS keep their native ones. The platform decides, not the window width: web on a phone also fades.
