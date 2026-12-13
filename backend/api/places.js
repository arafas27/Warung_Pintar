'use strict';
const { one, searchPlaces, wrap } = require('../lib/serp');

// GET /api/places?q=nama warung  ->  { places: [{ name, address, rating, reviewCount, dataId }] }
module.exports = wrap(async (query) => ({ places: await searchPlaces(one(query.q)) }));
