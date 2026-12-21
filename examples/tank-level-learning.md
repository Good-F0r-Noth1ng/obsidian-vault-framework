---
type: learning-note
preview: "A trailing average combines recent levels; the window that reduces isolated noise also delays a response to a genuine step."
keywords: [moving average, tank level, sampling]
---

# What a level average hides

Imagine a tank at 40 cm that rises to 46 cm between samples. A trailing three-reading average first combines 40, 40 and 46, returning 42 cm. With two more readings of 46 cm, successive averages reach 44 cm and then 46 cm. Shortening the window would follow the change sooner but smooth less noise.

These numbers are a worked example, not sensor measurements. They explain why the single reading and the average in the fictional literature note disagree. They do not establish how any real tank responds.
