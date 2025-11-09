import { NextRequest, NextResponse } from 'next/server';
import { QdrantAdapter } from '@/lib/qdrant-adapter';

/**
 * Clear all data from the Qdrant vector database
 * POST /api/pinecone-diag/clear
 */
export async function POST() {
  try {
    // Get the Qdrant service instance
    const qdrantService = QdrantAdapter.getInstance();
    
    // Initialize and delete collection
    await qdrantService.initialize();
    
    // Delete the collection to clear all data
    const response = await fetch(`http://qdrant:6333/collections/${(qdrantService as any).collectionName}`, {
      method: 'DELETE'
    });
    
    const deleteSuccess = response.ok;
    
    // Recreate the collection
    if (deleteSuccess) {
      await qdrantService.initialize();
    }
    
    // Get updated stats after clearing
    const stats = await qdrantService.getStats();
    
    // Return response based on operation success
    return NextResponse.json({
      success: deleteSuccess,
      message: deleteSuccess 
        ? 'Successfully cleared all data from Qdrant vector database'
        : 'Failed to clear Qdrant database - service may not be available',
      totalVectorCount: stats.totalVectorCount || 0
    });
  } catch (error) {
    console.error('Error clearing Qdrant:', error);
    return NextResponse.json({
      success: false,
      message: `Failed to clear Qdrant: ${error instanceof Error ? error.message : String(error)}`,
      totalVectorCount: 0
    });
  }
} 